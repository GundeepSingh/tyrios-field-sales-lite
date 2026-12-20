import 'package:core_storage/core_storage.dart';
import 'package:core_storage/src/repositories/sync_queue_repository_impl.dart';
import 'package:core_storage/src/store/hive_local_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/hive_test_harness.dart';

void main() {
  late HiveTestHarness hive;
  late SyncQueueRepository repository;

  SyncQueueRepository buildRepository() {
    return SyncQueueRepositoryImpl(
      HiveLocalStore<SyncEntry>(
        hiveStorage: hive.storage,
        boxName: HiveBoxes.syncQueue,
      ),
    );
  }

  SyncEntry entry({
    required String id,
    required String entityId,
    String operation = 'update',
    int retryCount = 0,
    Map<String, dynamic>? payload,
  }) {
    return SyncEntry(
      id: id,
      entityType: 'lead',
      entityId: entityId,
      operation: operation,
      payload: payload ?? {'id': entityId, 'version': 2},
      createdAt: DateTime.utc(2026, 3),
      retryCount: retryCount,
    );
  }

  setUp(() async {
    hive = await HiveTestHarness.open('tyrios_sync_queue_');
    repository = buildRepository();
  });

  tearDown(() async {
    await hive.close();
  });

  test('enqueues and removes a typed sync entry', () async {
    await repository.enqueue(entry(id: 'op-1', entityId: 'lead-1'));
    expect(await repository.getAll(), hasLength(1));
    expect((await repository.getAll()).single.payload['version'], 2);

    await repository.remove('op-1');
    expect(await repository.getAll(), isEmpty);
  });

  test('replaceAll rewrites the queue with the flattened snapshot', () async {
    await repository.enqueue(entry(id: 'op-1', entityId: 'lead-1'));
    await repository.enqueue(entry(id: 'op-2', entityId: 'lead-2'));

    await repository.replaceAll([
      entry(
        id: 'op-2',
        entityId: 'lead-2',
        payload: const {'id': 'lead-2', 'name': 'Latest'},
      ),
    ]);

    final stored = await repository.getAll();
    expect(stored, hasLength(1));
    expect(stored.single.id, 'op-2');
    expect(stored.single.payload['name'], 'Latest');
  });

  test('removeByEntity deletes every pending row for that record', () async {
    await repository.enqueue(entry(id: 'op-1', entityId: 'lead-1'));
    await repository.enqueue(
      entry(id: 'op-2', entityId: 'lead-1', operation: 'delete'),
    );
    await repository.enqueue(entry(id: 'op-3', entityId: 'lead-2'));

    await repository.removeByEntity(entityType: 'lead', entityId: 'lead-1');

    final stored = await repository.getAll();
    expect(stored, hasLength(1));
    expect(stored.single.entityId, 'lead-2');
  });

  test('clear empties the Hive outbox', () async {
    await repository.enqueue(entry(id: 'op-1', entityId: 'lead-1'));
    await repository.clear();

    expect(await repository.getAll(), isEmpty);
  });

  test('watchAll emits later queue writes', () async {
    final events = <List<SyncEntry>>[];
    final subscription = repository.watchAll().listen(events.add);
    addTearDown(subscription.cancel);

    await waitForWatch(() => events.isNotEmpty);
    expect(events.first, isEmpty);
    await Future<void>.delayed(Duration.zero);

    await repository.enqueue(entry(id: 'op-1', entityId: 'lead-1'));
    await waitForWatch(() => events.last.isNotEmpty);

    expect(events.last.single.id, 'op-1');
  });

  test('Hive queue rows survive a storage restart', () async {
    await repository.enqueue(
      entry(id: 'op-1', entityId: 'lead-1', retryCount: 2),
    );
    await hive.reopen();
    repository = buildRepository();

    final stored = (await repository.getAll()).single;
    expect(stored.id, 'op-1');
    expect(stored.retryCount, 2);
    expect(stored.payload['version'], 2);
  });
}
