import '../models/sync_entry.dart';

abstract class SyncQueueRepository {
  Future<List<SyncEntry>> getAll();

  Future<void> enqueue(SyncEntry entry);

  Future<void> replaceAll(List<SyncEntry> entries);

  Future<void> remove(String id);

  Future<void> removeByEntity({
    required String entityType,
    required String entityId,
  });

  Future<void> clear();

  Stream<List<SyncEntry>> watchAll();
}
