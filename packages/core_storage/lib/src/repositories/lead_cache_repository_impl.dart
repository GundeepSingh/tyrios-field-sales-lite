import '../models/lead_record.dart';
import '../store/local_store.dart';
import 'lead_cache_repository.dart';

class LeadCacheRepositoryImpl implements LeadCacheRepository {
  const LeadCacheRepositoryImpl(this._store);

  final LocalStore<LeadRecord> _store;

  @override
  Future<LeadRecord?> getById(String id) => _store.read(id);

  @override
  Future<List<LeadRecord>> getAll() => _store.readAll();

  @override
  Future<void> replaceAll(List<LeadRecord> leads) async {
    await _store.clear();
    await _store.writeAll({for (final lead in leads) lead.id: lead});
  }

  @override
  Future<void> upsert(LeadRecord lead) => _store.write(lead.id, lead);

  @override
  Future<void> delete(String id) => _store.delete(id);

  @override
  Future<void> clear() => _store.clear();

  @override
  Stream<List<LeadRecord>> watchAll() => _store.watchAll();
}
