import '../../domain/entities/lead.dart';
import '../../domain/lead_paging.dart';
import '../../domain/repositories/lead_repository.dart';
import '../datasources/lead_local_datasource.dart';
import '../models/lead_model.dart';

/// Reads and writes Hive only. Synchronization is owned by the sync engine.
class LeadRepositoryImpl implements LeadRepository {
  const LeadRepositoryImpl({required LeadLocalDataSource localDataSource})
    : _localDataSource = localDataSource;

  final LeadLocalDataSource _localDataSource;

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
  Future<void> saveLocal(Lead lead) {
    return _localDataSource.upsert(LeadModel.fromEntity(lead));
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
