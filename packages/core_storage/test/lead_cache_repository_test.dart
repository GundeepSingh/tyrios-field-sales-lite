import 'package:core_storage/core_storage.dart';
import 'package:core_storage/src/repositories/lead_cache_repository_impl.dart';
import 'package:core_storage/src/store/hive_local_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/hive_test_harness.dart';

void main() {
  late HiveTestHarness hive;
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

  LeadCacheRepository buildRepository() {
    return LeadCacheRepositoryImpl(
      HiveLocalStore<LeadRecord>(
        hiveStorage: hive.storage,
        boxName: HiveBoxes.leads,
      ),
    );
  }

  setUp(() async {
    hive = await HiveTestHarness.open('tyrios_lead_cache_');
    repository = buildRepository();
  });

  tearDown(() async {
    await hive.close();
  });

  test('replaceAll persists type-safe lead records', () async {
    await repository.replaceAll([lead]);

    final stored = await repository.getById('lead-1');
    expect(stored?.status, 'qualified');
    expect(stored?.version, 2);
    expect(stored?.updatedAt, DateTime.utc(2026, 2));
    expect(await repository.getAll(), hasLength(1));
  });

  test('upsert overwrites an existing lead and delete removes it', () async {
    await repository.upsert(lead);
    await repository.upsert(
      LeadRecord(
        id: 'lead-1',
        name: 'Ada Lovelace',
        company: 'Tyrios',
        phone: '9999999999',
        status: 'contacted',
        assignedTo: 'rep-1',
        version: 3,
        updatedAt: DateTime.utc(2026, 2, 3),
      ),
    );

    expect((await repository.getById('lead-1'))?.name, 'Ada Lovelace');
    expect(await repository.getById('missing'), isNull);

    await repository.delete('lead-1');
    expect(await repository.getAll(), isEmpty);
  });

  test('replaceAll drops records that are no longer in the snapshot', () async {
    await repository.replaceAll([
      lead,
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
    ]);

    await repository.replaceAll([lead]);

    expect(await repository.getById('lead-2'), isNull);
    expect((await repository.getAll()).single.id, 'lead-1');
  });

  test('clear removes every cached lead', () async {
    await repository.replaceAll([lead]);
    await repository.clear();

    expect(await repository.getAll(), isEmpty);
  });

  test('watchAll emits the current cache and later writes', () async {
    await repository.replaceAll([lead]);

    final events = <List<LeadRecord>>[];
    final subscription = repository.watchAll().listen(events.add);
    addTearDown(subscription.cancel);

    await waitForWatch(() => events.isNotEmpty);
    expect(events.first, hasLength(1));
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
    await waitForWatch(() => events.last.length == 2);

    expect(
      events.last.map((item) => item.id),
      containsAll(['lead-1', 'lead-2']),
    );
  });

  test('Hive lead cache survives a storage restart', () async {
    await repository.upsert(lead);
    await hive.reopen();
    repository = buildRepository();

    final stored = await repository.getById('lead-1');
    expect(stored?.name, 'Ada');
    expect(stored?.status, 'qualified');
    expect(stored?.updatedAt, DateTime.utc(2026, 2));
  });
}
