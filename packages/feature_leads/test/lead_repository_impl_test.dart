import 'package:core_storage/core_storage.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:feature_leads/src/data/datasources/lead_local_datasource.dart';
import 'package:feature_leads/src/data/repositories/lead_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads and writes stay on the local cache', () async {
    final cache = MemoryLeadCache();
    final repository = LeadRepositoryImpl(
      localDataSource: LeadLocalDataSource(cache),
    );

    await repository.saveLocal(
      Lead(
        id: 'lead-1',
        name: 'Ada',
        company: 'Tyrios',
        phone: '9999999999',
        status: LeadStatus.newLead,
        assignedTo: 'rep-1',
        version: 1,
        updatedAt: DateTime.utc(2026, 4),
      ),
    );

    final page = await repository.getLeads(page: 1);
    expect(page.items.single.name, 'Ada');

    await repository.deleteLocal('lead-1');
    expect((await repository.getLeads(page: 1)).items, isEmpty);
  });
}

class MemoryLeadCache implements LeadCacheRepository {
  final Map<String, LeadRecord> _leads = {};

  @override
  Future<void> clear() async => _leads.clear();

  @override
  Future<void> delete(String id) async => _leads.remove(id);

  @override
  Future<List<LeadRecord>> getAll() async => _leads.values.toList();

  @override
  Future<LeadRecord?> getById(String id) async => _leads[id];

  @override
  Future<void> replaceAll(List<LeadRecord> leads) async {
    _leads
      ..clear()
      ..addEntries(leads.map((lead) => MapEntry(lead.id, lead)));
  }

  @override
  Future<void> upsert(LeadRecord lead) async => _leads[lead.id] = lead;

  @override
  Stream<List<LeadRecord>> watchAll() async* {
    yield await getAll();
  }
}
