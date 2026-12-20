import '../models/sync_record.dart';
import '../store/local_store.dart';
import 'sync_record_repository.dart';

class SyncRecordRepositoryImpl implements SyncRecordRepository {
  const SyncRecordRepositoryImpl(this._store);

  final LocalStore<SyncRecord> _store;

  @override
  Future<SyncRecord?> get(String entityType) => _store.read(entityType);

  @override
  Future<void> save(SyncRecord record) =>
      _store.write(record.entityType, record);

  @override
  Future<void> clear() => _store.clear();
}
