import 'package:core_storage/core_storage.dart';
import 'package:core_storage/src/repositories/sync_record_repository_impl.dart';
import 'package:core_storage/src/store/hive_local_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/hive_test_harness.dart';

void main() {
  late HiveTestHarness hive;
  late SyncRecordRepository repository;

  SyncRecordRepository buildRepository() {
    return SyncRecordRepositoryImpl(
      HiveLocalStore<SyncRecord>(
        hiveStorage: hive.storage,
        boxName: HiveBoxes.syncMeta,
      ),
    );
  }

  setUp(() async {
    hive = await HiveTestHarness.open('tyrios_sync_meta_');
    repository = buildRepository();
  });

  tearDown(() async {
    await hive.close();
  });

  test('persists the last successful sync time', () async {
    await repository.save(
      SyncRecord(entityType: 'lead', lastSyncedAt: DateTime.utc(2026, 4)),
    );

    final stored = await repository.get('lead');
    expect(stored?.lastSyncedAt, DateTime.utc(2026, 4));
  });

  test('overwrites the previous sync metadata for the same entity', () async {
    await repository.save(
      SyncRecord(entityType: 'lead', lastSyncedAt: DateTime.utc(2026, 4)),
    );
    await repository.save(
      SyncRecord(entityType: 'lead', lastSyncedAt: DateTime.utc(2026, 4, 2)),
    );

    expect(
      (await repository.get('lead'))?.lastSyncedAt,
      DateTime.utc(2026, 4, 2),
    );
    expect(await repository.get('contact'), isNull);
  });

  test('clear removes stored sync metadata', () async {
    await repository.save(
      SyncRecord(entityType: 'lead', lastSyncedAt: DateTime.utc(2026, 4)),
    );
    await repository.clear();

    expect(await repository.get('lead'), isNull);
  });

  test('Hive sync metadata survives a storage restart', () async {
    await repository.save(
      SyncRecord(entityType: 'lead', lastSyncedAt: DateTime.utc(2026, 4, 3)),
    );
    await hive.reopen();
    repository = buildRepository();

    expect(
      (await repository.get('lead'))?.lastSyncedAt,
      DateTime.utc(2026, 4, 3),
    );
  });
}
