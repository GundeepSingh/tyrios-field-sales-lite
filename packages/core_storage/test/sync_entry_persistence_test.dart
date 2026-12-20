import 'package:core_storage/core_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'helpers/hive_test_harness.dart';

void main() {
  late HiveTestHarness hive;

  final entry = SyncEntry(
    id: 'op-1',
    entityType: 'lead',
    entityId: 'lead-1',
    operation: 'update',
    payload: const {
      'id': 'lead-1',
      'name': 'Ada',
      'version': 4,
      'updatedAt': '2026-03-02T00:00:00.000Z',
    },
    createdAt: DateTime.utc(2026, 3, 2, 8, 30),
    retryCount: 3,
  );

  setUp(() async {
    hive = await HiveTestHarness.open('tyrios_sync_entry_');
  });

  tearDown(() async {
    await hive.close();
  });

  test('Hive adapter round-trips every SyncEntry field', () async {
    final box = await hive.storage.syncQueueBox();
    await box.put(entry.id, entry);

    final stored = box.get(entry.id);
    expect(stored?.id, 'op-1');
    expect(stored?.entityType, 'lead');
    expect(stored?.entityId, 'lead-1');
    expect(stored?.operation, 'update');
    expect(stored?.payload['name'], 'Ada');
    expect(stored?.payload['version'], 4);
    expect(stored?.payload['updatedAt'], '2026-03-02T00:00:00.000Z');
    expect(stored?.createdAt, DateTime.utc(2026, 3, 2, 8, 30));
    expect(stored?.retryCount, 3);
    expect(Hive.isAdapterRegistered(2), isTrue);
  });

  test('SyncEntry rows persist after Hive is closed and reopened', () async {
    final box = await hive.storage.syncQueueBox();
    await box.put(entry.id, entry);
    await hive.reopen();

    final reopened = await hive.storage.syncQueueBox();
    final stored = reopened.get('op-1');

    expect(reopened.length, 1);
    expect(stored?.operation, 'update');
    expect(stored?.payload['name'], 'Ada');
    expect(stored?.createdAt, DateTime.utc(2026, 3, 2, 8, 30));
    expect(stored?.retryCount, 3);
  });

  test('copyWith keeps identity while updating retry state', () {
    final retried = entry.copyWith(retryCount: 4);

    expect(retried.id, entry.id);
    expect(retried.entityId, entry.entityId);
    expect(retried.createdAt, entry.createdAt);
    expect(retried.retryCount, 4);
    expect(retried.payload['name'], 'Ada');
  });
}
