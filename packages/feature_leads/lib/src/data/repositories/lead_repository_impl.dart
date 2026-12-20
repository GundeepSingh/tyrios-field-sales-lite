import 'package:core_common/core_common.dart';

import '../../domain/entities/lead.dart';
import '../../domain/lead_access_policy.dart';
import '../../domain/lead_actor_reader.dart';
import '../../domain/lead_mutation_exception.dart';
import '../../domain/lead_paging.dart';
import '../../domain/repositories/lead_repository.dart';
import '../datasources/lead_local_datasource.dart';
import '../models/lead_model.dart';

/// Reads and writes Hive only. User writes are authorized here, not in the UI.
/// Sync pulls bypass this path so server Won/Lost values can still land locally.
class LeadRepositoryImpl implements LeadRepository {
  const LeadRepositoryImpl({
    required LeadLocalDataSource localDataSource,
    required LeadActorReader actorReader,
    LeadAccessPolicy accessPolicy = const LeadAccessPolicy(),
    AppLogger logger = const AppLogger(),
  }) : _localDataSource = localDataSource,
       _actorReader = actorReader,
       _accessPolicy = accessPolicy,
       _logger = logger;

  final LeadLocalDataSource _localDataSource;
  final LeadActorReader _actorReader;
  final LeadAccessPolicy _accessPolicy;
  final AppLogger _logger;

  @override
  Future<LeadPage> getLeads({required int page, String query = ''}) async {
    final leads = _filter(await _localDataSource.readLeads(), query);
    return LeadPage(
      items: _page(leads, page).map((model) => model.toEntity()).toList(),
      page: page,
      total: leads.length,
    );
  }

  @override
  Stream<List<Lead>> watchLeads({String query = ''}) {
    return _localDataSource.watchLeads().map(
      (leads) =>
          _filter(leads, query).map((model) => model.toEntity()).toList(),
    );
  }

  @override
  Future<Lead?> getById(String id) async {
    final lead = await _localDataSource.readById(id);
    return lead?.toEntity();
  }

  @override
  Future<void> saveLocal(Lead lead) async {
    final actor = await _actorReader.currentActor();
    if (actor == null) {
      _logger.error(
        AppLogger.leads,
        'hive write denied id=${lead.id} reason=unauthenticated',
      );
      throw const LeadMutationException('Sign in to change leads');
    }

    final existing = await _localDataSource.readById(lead.id);
    if (!_accessPolicy.canChangeStatus(
      previous: existing == null
          ? null
          : LeadModel.statusFromString(existing.status),
      next: lead.status,
      isManager: actor.isManager,
    )) {
      _logger.error(
        AppLogger.leads,
        'hive write denied id=${lead.id} status=${lead.status.name} '
        'actor=${actor.userId} manager=${actor.isManager}',
      );
      throw const LeadMutationException(
        'Only managers are allowed to set status won/lost. Please login as a manager',
      );
    }

    await _localDataSource.upsert(LeadModel.fromEntity(lead));
    _logger.info(
      AppLogger.leads,
      'hive write ok id=${lead.id} version=${lead.version} '
      'updatedAt=${lead.updatedAt.toUtc().toIso8601String()}',
    );
  }

  @override
  Future<void> deleteLocal(String id) async {
    await _localDataSource.delete(id);
    _logger.info(AppLogger.leads, 'hive delete ok id=$id');
  }

  List<LeadModel> _filter(List<LeadModel> leads, String query) {
    final search = query.trim().toLowerCase();
    final filtered = search.isEmpty
        ? List<LeadModel>.from(leads)
        : leads
              .where((lead) => lead.name.toLowerCase().contains(search))
              .toList();
    filtered.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return filtered;
  }

  List<LeadModel> _page(List<LeadModel> leads, int page) {
    const pageSize = LeadPaging.pageSize;
    final start = (page - 1) * pageSize;
    if (start >= leads.length) {
      return const [];
    }
    final end = start + pageSize > leads.length
        ? leads.length
        : start + pageSize;
    return leads.sublist(start, end);
  }
}
