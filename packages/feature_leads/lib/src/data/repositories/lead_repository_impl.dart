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
  }) : _localDataSource = localDataSource,
       _actorReader = actorReader,
       _accessPolicy = accessPolicy;

  final LeadLocalDataSource _localDataSource;
  final LeadActorReader _actorReader;
  final LeadAccessPolicy _accessPolicy;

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
      throw const LeadMutationException(
        'Only managers can mark a lead Won or Lost',
      );
    }

    await _localDataSource.upsert(LeadModel.fromEntity(lead));
  }

  @override
  Future<void> deleteLocal(String id) => _localDataSource.delete(id);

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
