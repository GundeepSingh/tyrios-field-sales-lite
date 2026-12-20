import '../models/sync_entry.dart';
import '../store/local_store.dart';
import 'sync_queue_repository.dart';

class SyncQueueRepositoryImpl implements SyncQueueRepository {
  const SyncQueueRepositoryImpl(this._store);

  final LocalStore<SyncEntry> _store;

  @override
  Future<List<SyncEntry>> getAll() => _store.readAll();

  @override
  Future<void> enqueue(SyncEntry entry) => _store.write(entry.id, entry);

  @override
  Future<void> replaceAll(List<SyncEntry> entries) async {
    await _store.clear();
    await _store.writeAll({for (final entry in entries) entry.id: entry});
  }

  @override
  Future<void> remove(String id) => _store.delete(id);

  @override
  Future<void> removeByEntity({
    required String entityType,
    required String entityId,
  }) async {
    final entries = await _store.readAll();
    for (final entry in entries) {
      if (entry.entityType == entityType && entry.entityId == entityId) {
        await _store.delete(entry.id);
      }
    }
  }

  @override
  Future<void> clear() => _store.clear();

  @override
  Stream<List<SyncEntry>> watchAll() => _store.watchAll();
}
