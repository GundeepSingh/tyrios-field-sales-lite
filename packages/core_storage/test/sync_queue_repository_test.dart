import 'dart:io';

import 'package:core_storage/core_storage.dart';
import 'package:core_storage/src/repositories/sync_queue_repository_impl.dart';
import 'package:core_storage/src/store/hive_local_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory hiveDir;
  late HiveStorage storage;
  late SyncQueueRepository repository;

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('tyrios_sync_queue_');
    storage = HiveStorage();
    await storage.init(path: hiveDir.path);
    repository = SyncQueueRepositoryImpl(
      HiveLocalStore<SyncEntry>(
        hiveStorage: storage,
        boxName: HiveBoxes.syncQueue,
      ),
    );
  });

  tearDown(() async {
    await storage.dispose();
    if (hiveDir.existsSync()) {
      await hiveDir.delete(recursive: true);
    }
  });

  test('enqueues and removes a typed sync entry', () async {
    final entry = SyncEntry(
      id: 'op-1',
      entityType: 'lead',
      entityId: 'lead-1',
      operation: 'update',
      payload: const {'id': 'lead-1', 'version': 2},
      createdAt: DateTime.utc(2026, 3),
    );

    await repository.enqueue(entry);
    expect(await repository.getAll(), hasLength(1));
    expect((await repository.getAll()).single.payload['version'], 2);

    await repository.remove('op-1');
    expect(await repository.getAll(), isEmpty);
  });
}
