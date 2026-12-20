import 'dart:io';

import 'package:core_storage/core_storage.dart';
import 'package:core_storage/src/repositories/sync_record_repository_impl.dart';
import 'package:core_storage/src/store/hive_local_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory hiveDir;
  late HiveStorage storage;
  late SyncRecordRepository repository;

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('tyrios_sync_meta_');
    storage = HiveStorage();
    await storage.init(path: hiveDir.path);
    repository = SyncRecordRepositoryImpl(
      HiveLocalStore<SyncRecord>(
        hiveStorage: storage,
        boxName: HiveBoxes.syncMeta,
      ),
    );
  });

  tearDown(() async {
    await storage.dispose();
    if (hiveDir.existsSync()) {
      await hiveDir.delete(recursive: true);
    }
  });

  test('persists the last successful sync time', () async {
    await repository.save(
      SyncRecord(entityType: 'lead', lastSyncedAt: DateTime.utc(2026, 4)),
    );

    final stored = await repository.get('lead');
    expect(stored?.lastSyncedAt, DateTime.utc(2026, 4));
  });
}
