import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemoryQueueRepository queue;
  late MemorySyncRecordRepository records;
  late FakeConnectivityMonitor connectivity;
  late FakeLeadAdapter adapter;
  late SyncService service;

  setUp(() {
    queue = MemoryQueueRepository();
    records = MemorySyncRecordRepository();
    connectivity = FakeConnectivityMonitor(online: true);
    adapter = FakeLeadAdapter();
    final registry = SyncRegistry()..register(adapter);
    service = SyncService(
      registry: registry,
      queueRepository: queue,
      syncRecordRepository: records,
      connectivityMonitor: connectivity,
      clock: () => DateTime.utc(2026, 4),
      retryPolicy: const RetryPolicy(
        initialDelay: Duration.zero,
        maxDelay: Duration.zero,
      ),
    );
  });

  tearDown(() async {
    await service.dispose();
  });

  test('uploads pending changes before pulling server data', () async {
    adapter.local['lead-1'] = _lead(
      id: 'lead-1',
      name: 'Local',
      updatedAt: DateTime.utc(2026, 4, 2),
    );
    await queue.enqueue(
      SyncEntry(
        id: 'op-1',
        entityType: 'lead',
        entityId: 'lead-1',
        operation: 'update',
        payload: adapter.local['lead-1']!,
        createdAt: DateTime.utc(2026, 4, 2),
      ),
    );
    adapter.remote['lead-1'] = _lead(
      id: 'lead-1',
      name: 'Server',
      updatedAt: DateTime.utc(2026, 4),
    );

    final outcome = await service.sync();

    expect(outcome, SyncOutcome.success);
    expect(adapter.calls, ['update', 'pull']);
    expect(adapter.local['lead-1']?['name'], 'Local');
    expect(await queue.getAll(), isEmpty);
    expect((await records.get('lead'))?.lastSyncedAt, DateTime.utc(2026, 4));
  });

  test('does not sync while offline', () async {
    connectivity.online = false;
    adapter.remote['lead-1'] = _lead(
      id: 'lead-1',
      name: 'Server',
      updatedAt: DateTime.utc(2026, 4),
    );

    final outcome = await service.sync();

    expect(outcome, SyncOutcome.offline);
    expect(adapter.calls, isEmpty);
    expect(adapter.local, isEmpty);
  });

  test('pull writes through updateItemSync and does not enqueue', () async {
    adapter.remote['lead-1'] = _lead(
      id: 'lead-1',
      name: 'Server',
      updatedAt: DateTime.utc(2026, 4),
    );

    await service.sync();

    expect(adapter.local['lead-1']?['name'], 'Server');
    expect(adapter.updateItemSyncCalls, 1);
    expect(await queue.getAll(), isEmpty);
  });

  test('flattens create plus updates into a single create upload', () async {
    adapter.local['lead-1'] = _lead(
      id: 'lead-1',
      name: 'Latest',
      updatedAt: DateTime.utc(2026, 4, 3),
    );
    await queue.enqueue(
      SyncEntry(
        id: 'op-1',
        entityType: 'lead',
        entityId: 'lead-1',
        operation: 'create',
        payload: _lead(
          id: 'lead-1',
          name: 'Original',
          updatedAt: DateTime.utc(2026, 4, 2),
        ),
        createdAt: DateTime.utc(2026, 4, 2),
      ),
    );
    await queue.enqueue(
      SyncEntry(
        id: 'op-2',
        entityType: 'lead',
        entityId: 'lead-1',
        operation: 'update',
        payload: adapter.local['lead-1']!,
        createdAt: DateTime.utc(2026, 4, 3),
      ),
    );

    await service.sync();

    expect(adapter.calls.where((call) => call == 'create'), hasLength(1));
    expect(adapter.calls.where((call) => call == 'update'), isEmpty);
    expect(adapter.remote['lead-1']?['name'], 'Latest');
    expect(await queue.getAll(), isEmpty);
  });

  test('uploads a pending delete and removes the local row', () async {
    adapter.local['lead-1'] = _lead(
      id: 'lead-1',
      name: 'Gone',
      updatedAt: DateTime.utc(2026, 4, 2),
    );
    adapter.remote['lead-1'] = adapter.local['lead-1']!;
    await queue.enqueue(
      SyncEntry(
        id: 'op-1',
        entityType: 'lead',
        entityId: 'lead-1',
        operation: 'delete',
        payload: adapter.local['lead-1']!,
        createdAt: DateTime.utc(2026, 4, 2),
      ),
    );

    await service.sync();

    expect(adapter.calls, containsAll(['delete', 'pull']));
    expect(adapter.local, isEmpty);
    expect(adapter.remote, isEmpty);
    expect(await queue.getAll(), isEmpty);
  });

  test(
    'keeps the newer local pending write when the server is older',
    () async {
      adapter.local['lead-1'] = _lead(
        id: 'lead-1',
        name: 'Local',
        updatedAt: DateTime.utc(2026, 4, 3),
      );
      adapter.remote['lead-1'] = _lead(
        id: 'lead-1',
        name: 'Server',
        updatedAt: DateTime.utc(2026, 4, 2),
      );
      adapter.failUpdates = true;
      await queue.enqueue(
        SyncEntry(
          id: 'op-1',
          entityType: 'lead',
          entityId: 'lead-1',
          operation: 'update',
          payload: adapter.local['lead-1']!,
          createdAt: DateTime.utc(2026, 4, 3),
        ),
      );

      final outcome = await service.sync();

      expect(outcome, SyncOutcome.failure);
      expect(adapter.local['lead-1']?['name'], 'Local');
      expect(await queue.getAll(), isNotEmpty);
    },
  );

  test(
    'LastWriteWin applies a newer server row and drops the pending write',
    () async {
      adapter.local['lead-1'] = _lead(
        id: 'lead-1',
        name: 'Local',
        updatedAt: DateTime.utc(2026, 4, 2),
      );
      adapter.remote['lead-1'] = _lead(
        id: 'lead-1',
        name: 'Server',
        updatedAt: DateTime.utc(2026, 4, 3),
      );
      adapter.failUpdates = true;
      await queue.enqueue(
        SyncEntry(
          id: 'op-1',
          entityType: 'lead',
          entityId: 'lead-1',
          operation: 'update',
          payload: adapter.local['lead-1']!,
          createdAt: DateTime.utc(2026, 4, 2),
        ),
      );

      await service.sync();

      expect(adapter.local['lead-1']?['name'], 'Server');
      expect(await queue.getAll(), isEmpty);
    },
  );

  test('LastWriteWin keeps the local row when timestamps are equal', () async {
    final timestamp = DateTime.utc(2026, 4, 2);
    adapter.local['lead-1'] = _lead(
      id: 'lead-1',
      name: 'Local',
      updatedAt: timestamp,
    );
    adapter.remote['lead-1'] = _lead(
      id: 'lead-1',
      name: 'Server',
      updatedAt: timestamp,
    );
    adapter.failUpdates = true;
    await queue.enqueue(
      SyncEntry(
        id: 'op-1',
        entityType: 'lead',
        entityId: 'lead-1',
        operation: 'update',
        payload: adapter.local['lead-1']!,
        createdAt: timestamp,
      ),
    );

    await service.sync();

    expect(adapter.local['lead-1']?['name'], 'Local');
    expect(await queue.getAll(), isNotEmpty);
  });

  test(
    'LastWriteWin overwrites a stale local row that has no pending write',
    () async {
      adapter.local['lead-1'] = _lead(
        id: 'lead-1',
        name: 'Local',
        updatedAt: DateTime.utc(2026, 4),
      );
      adapter.remote['lead-1'] = _lead(
        id: 'lead-1',
        name: 'Server',
        updatedAt: DateTime.utc(2026, 4, 2),
      );

      await service.sync();

      expect(adapter.local['lead-1']?['name'], 'Server');
    },
  );

  test('removes a local row that disappeared on the server', () async {
    adapter.local['lead-1'] = _lead(
      id: 'lead-1',
      name: 'Stale',
      updatedAt: DateTime.utc(2026, 4),
    );

    await service.sync();

    expect(adapter.local, isEmpty);
  });

  test('keeps a local-only row that is still waiting in the outbox', () async {
    adapter.local['lead-1'] = _lead(
      id: 'lead-1',
      name: 'Offline',
      updatedAt: DateTime.utc(2026, 4, 2),
    );
    adapter.failCreates = true;
    await queue.enqueue(
      SyncEntry(
        id: 'op-1',
        entityType: 'lead',
        entityId: 'lead-1',
        operation: 'create',
        payload: adapter.local['lead-1']!,
        createdAt: DateTime.utc(2026, 4, 2),
      ),
    );

    await service.sync();

    expect(adapter.local['lead-1']?['name'], 'Offline');
    expect((await queue.getAll()).single.retryCount, 1);
  });

  test('increments retryCount when an upload fails', () async {
    adapter.local['lead-1'] = _lead(
      id: 'lead-1',
      name: 'Local',
      updatedAt: DateTime.utc(2026, 4, 3),
    );
    adapter.failUpdates = true;
    await queue.enqueue(
      SyncEntry(
        id: 'op-1',
        entityType: 'lead',
        entityId: 'lead-1',
        operation: 'update',
        payload: adapter.local['lead-1']!,
        createdAt: DateTime.utc(2026, 4, 3),
      ),
    );

    await service.sync();

    expect((await queue.getAll()).single.retryCount, 1);
  });

  test('retries a failed upload after backoff', () async {
    adapter.local['lead-1'] = _lead(
      id: 'lead-1',
      name: 'Local',
      updatedAt: DateTime.utc(2026, 4, 3),
    );
    adapter.failUpdates = true;
    await queue.enqueue(
      SyncEntry(
        id: 'op-1',
        entityType: 'lead',
        entityId: 'lead-1',
        operation: 'update',
        payload: adapter.local['lead-1']!,
        createdAt: DateTime.utc(2026, 4, 3),
      ),
    );

    await service.sync();
    expect(await queue.getAll(), isNotEmpty);

    adapter.failUpdates = false;
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(adapter.calls.where((call) => call == 'update').length, 2);
    expect(await queue.getAll(), isEmpty);
  });

  test('coalesces overlapping sync calls into one run', () async {
    adapter.remote['lead-1'] = _lead(
      id: 'lead-1',
      name: 'Server',
      updatedAt: DateTime.utc(2026, 4),
    );
    adapter.pullDelay = const Duration(milliseconds: 30);

    final first = service.sync();
    final second = service.sync();
    await Future.wait([first, second]);

    expect(adapter.calls.where((call) => call == 'pull'), hasLength(1));
  });
}

Map<String, dynamic> _lead({
  required String id,
  required String name,
  required DateTime updatedAt,
}) {
  return {'id': id, 'name': name, 'updatedAt': updatedAt.toIso8601String()};
}

class FakeConnectivityMonitor implements ConnectivityMonitor {
  FakeConnectivityMonitor({required this.online});

  bool online;

  @override
  Future<bool> get isOnline async => online;

  @override
  Stream<bool> get onStatusChanged => const Stream.empty();
}

class MemoryQueueRepository implements SyncQueueRepository {
  final Map<String, SyncEntry> _entries = {};

  @override
  Future<void> clear() async => _entries.clear();

  @override
  Future<void> enqueue(SyncEntry entry) async => _entries[entry.id] = entry;

  @override
  Future<List<SyncEntry>> getAll() async => _entries.values.toList();

  @override
  Future<void> remove(String id) async => _entries.remove(id);

  @override
  Future<void> removeByEntity({
    required String entityType,
    required String entityId,
  }) async {
    _entries.removeWhere(
      (_, entry) =>
          entry.entityType == entityType && entry.entityId == entityId,
    );
  }

  @override
  Future<void> replaceAll(List<SyncEntry> entries) async {
    _entries
      ..clear()
      ..addEntries(entries.map((entry) => MapEntry(entry.id, entry)));
  }

  @override
  Stream<List<SyncEntry>> watchAll() async* {
    yield await getAll();
  }
}

class MemorySyncRecordRepository implements SyncRecordRepository {
  final Map<String, SyncRecord> _records = {};

  @override
  Future<void> clear() async => _records.clear();

  @override
  Future<SyncRecord?> get(String entityType) async => _records[entityType];

  @override
  Future<void> save(SyncRecord record) async {
    _records[record.entityType] = record;
  }
}

class FakeLeadAdapter implements SyncEntityAdapter {
  final Map<String, Map<String, dynamic>> local = {};
  final Map<String, Map<String, dynamic>> remote = {};
  final List<String> calls = [];
  int updateItemSyncCalls = 0;
  bool failUpdates = false;
  bool failCreates = false;
  Duration pullDelay = Duration.zero;

  @override
  String get entityType => 'lead';

  @override
  Future<Map<String, dynamic>> createRemote(
    Map<String, dynamic> payload,
  ) async {
    calls.add('create');
    if (failCreates) {
      throw Exception('create failed');
    }
    remote[payload['id'] as String] = payload;
    return payload;
  }

  @override
  Future<void> deleteLocal(String id) async {
    local.remove(id);
  }

  @override
  Future<void> deleteRemote(String id) async {
    calls.add('delete');
    remote.remove(id);
  }

  @override
  String idOf(Map<String, dynamic> payload) => payload['id'] as String;

  @override
  Future<List<Map<String, dynamic>>> pullRemote() async {
    calls.add('pull');
    if (pullDelay > Duration.zero) {
      await Future<void>.delayed(pullDelay);
    }
    return remote.values.toList();
  }

  @override
  Future<List<Map<String, dynamic>>> readAllLocal() async =>
      local.values.toList();

  @override
  Future<Map<String, dynamic>?> readLocal(String id) async => local[id];

  @override
  Future<void> updateItemSync(Map<String, dynamic> payload) async {
    updateItemSyncCalls += 1;
    local[payload['id'] as String] = payload;
  }

  @override
  Future<Map<String, dynamic>> updateRemote(
    Map<String, dynamic> payload,
  ) async {
    calls.add('update');
    if (failUpdates) {
      throw Exception('upload failed');
    }
    remote[payload['id'] as String] = payload;
    return payload;
  }

  @override
  DateTime updatedAtOf(Map<String, dynamic> payload) {
    return DateTime.parse(payload['updatedAt'] as String);
  }
}
