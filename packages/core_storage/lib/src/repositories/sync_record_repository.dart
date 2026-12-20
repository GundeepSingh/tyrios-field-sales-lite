import '../models/sync_record.dart';

abstract class SyncRecordRepository {
  Future<SyncRecord?> get(String entityType);

  Future<void> save(SyncRecord record);

  Future<void> clear();
}
