import 'dart:io';

import 'package:core_storage/core_storage.dart';
import 'package:core_storage/src/repositories/lead_cache_repository_impl.dart';
import 'package:core_storage/src/store/hive_local_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory hiveDir;
  late HiveStorage storage;
  late LeadCacheRepository repository;

  final lead = LeadRecord(
    id: 'lead-1',
    name: 'Ada',
    company: 'Tyrios',
    phone: '9999999999',
    status: 'qualified',
    assignedTo: 'rep-1',
    version: 2,
    updatedAt: DateTime.utc(2026, 2),
  );

  setUp(() async {
    hiveDir = await Directory.systemTemp.createTemp('tyrios_lead_cache_');
    storage = HiveStorage();
    await storage.init(path: hiveDir.path);
    repository = LeadCacheRepositoryImpl(
      HiveLocalStore<LeadRecord>(
        hiveStorage: storage,
        boxName: HiveBoxes.leads,
      ),
    );
  });

  tearDown(() async {
    await storage.dispose();
    if (hiveDir.existsSync()) {
      await hiveDir.delete(recursive: true);
    }
  });

  test('replaceAll persists type-safe lead records', () async {
    await repository.replaceAll([lead]);

    final stored = await repository.getById('lead-1');
    expect(stored?.status, 'qualified');
    expect(await repository.getAll(), hasLength(1));
  });

  test('watchAll emits the current cache and later writes', () async {
    await repository.replaceAll([lead]);

    final events = <List<LeadRecord>>[];
    final subscription = repository.watchAll().listen(events.add);
    await Future<void>.delayed(Duration.zero);

    await repository.upsert(
      LeadRecord(
        id: 'lead-2',
        name: 'Grace',
        company: 'Tyrios',
        phone: '8888888888',
        status: 'new',
        assignedTo: 'rep-1',
        version: 1,
        updatedAt: DateTime.utc(2026, 2, 2),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();

    expect(events.first, hasLength(1));
    expect(
      events.last.map((item) => item.id),
      containsAll(['lead-1', 'lead-2']),
    );
  });
}
