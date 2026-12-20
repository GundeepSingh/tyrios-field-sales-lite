import 'dart:async';

import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StreamConnectivityMonitor connectivity;
  late RecordingSyncService syncService;
  late SyncCoordinator coordinator;

  setUp(() {
    connectivity = StreamConnectivityMonitor(online: false);
    syncService = RecordingSyncService();
    coordinator = SyncCoordinator(
      syncService: syncService,
      connectivityMonitor: connectivity,
    );
  });

  tearDown(() async {
    await coordinator.dispose();
    await connectivity.dispose();
  });

  test('does not sync on reconnect until the user is authenticated', () async {
    await coordinator.start();
    connectivity.emit(true);
    await Future<void>.delayed(Duration.zero);

    expect(syncService.syncCalls, 0);
  });

  test('syncs after authentication and again after reconnect', () async {
    await coordinator.start();
    coordinator.onAuthenticated();
    await Future<void>.delayed(Duration.zero);
    expect(syncService.syncCalls, 1);

    connectivity.emit(true);
    await Future<void>.delayed(Duration.zero);
    expect(syncService.syncCalls, 2);
  });

  test('syncs when the app returns to the foreground', () async {
    connectivity.online = true;
    await coordinator.start();
    coordinator.onAuthenticated();
    await Future<void>.delayed(Duration.zero);

    coordinator.onAppResumed();
    await Future<void>.delayed(Duration.zero);

    expect(syncService.syncCalls, 2);
  });

  test('keeps syncing in the background while authenticated', () async {
    await coordinator.dispose();
    coordinator = SyncCoordinator(
      syncService: syncService,
      connectivityMonitor: connectivity,
      backgroundInterval: const Duration(milliseconds: 30),
    );
    connectivity.online = true;
    await coordinator.start();
    coordinator.onAuthenticated();
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(syncService.syncCalls, greaterThan(1));
  });

  test('stops background sync after logout', () async {
    await coordinator.dispose();
    coordinator = SyncCoordinator(
      syncService: syncService,
      connectivityMonitor: connectivity,
      backgroundInterval: const Duration(milliseconds: 30),
    );
    connectivity.online = true;
    await coordinator.start();
    coordinator.onAuthenticated();
    await Future<void>.delayed(Duration.zero);
    coordinator.onUnauthenticated();
    final callsAfterLogout = syncService.syncCalls;

    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(syncService.syncCalls, callsAfterLogout);
  });
}

class StreamConnectivityMonitor implements ConnectivityMonitor {
  StreamConnectivityMonitor({required this.online});

  bool online;
  final _controller = StreamController<bool>.broadcast();

  void emit(bool value) {
    online = value;
    _controller.add(value);
  }

  Future<void> dispose() => _controller.close();

  @override
  Future<bool> get isOnline async => online;

  @override
  Stream<bool> get onStatusChanged => _controller.stream;
}

class RecordingSyncService extends SyncService {
  RecordingSyncService()
    : super(
        registry: SyncRegistry(),
        queueRepository: _EmptyQueue(),
        syncRecordRepository: _EmptyRecords(),
        connectivityMonitor: StreamConnectivityMonitor(online: true),
      );

  int syncCalls = 0;

  @override
  Future<SyncOutcome> sync() async {
    syncCalls += 1;
    return SyncOutcome.success;
  }
}

class _EmptyQueue implements SyncQueueRepository {
  @override
  Future<void> clear() async {}

  @override
  Future<void> enqueue(SyncEntry entry) async {}

  @override
  Future<List<SyncEntry>> getAll() async => const [];

  @override
  Future<void> remove(String id) async {}

  @override
  Future<void> removeByEntity({
    required String entityType,
    required String entityId,
  }) async {}

  @override
  Future<void> replaceAll(List<SyncEntry> entries) async {}

  @override
  Stream<List<SyncEntry>> watchAll() async* {
    yield const [];
  }
}

class _EmptyRecords implements SyncRecordRepository {
  @override
  Future<void> clear() async {}

  @override
  Future<SyncRecord?> get(String entityType) async => null;

  @override
  Future<void> save(SyncRecord record) async {}
}
