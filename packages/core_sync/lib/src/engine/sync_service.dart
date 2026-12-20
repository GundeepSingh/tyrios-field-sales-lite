import 'dart:async';

import 'package:core_storage/core_storage.dart';

import '../connectivity/connectivity_monitor.dart';
import '../models/sync_operation.dart';
import 'conflict_resolver.dart';
import 'queue_flattener.dart';
import 'sync_outcome.dart';
import 'sync_registry.dart';

/// Uploads the outbox, then pulls server state. Never blocks local reads/writes.
class SyncService {
  SyncService({
    required SyncRegistry registry,
    required SyncQueueRepository queueRepository,
    required SyncRecordRepository syncRecordRepository,
    required ConnectivityMonitor connectivityMonitor,
    QueueFlattener flattener = const QueueFlattener(),
    ConflictResolver conflictResolver = const ConflictResolver(),
    DateTime Function()? clock,
    this.retryDelay = const Duration(milliseconds: 400),
  }) : _registry = registry,
       _queueRepository = queueRepository,
       _syncRecordRepository = syncRecordRepository,
       _connectivityMonitor = connectivityMonitor,
       _flattener = flattener,
       _conflictResolver = conflictResolver,
       _clock = clock ?? DateTime.now;

  final SyncRegistry _registry;
  final SyncQueueRepository _queueRepository;
  final SyncRecordRepository _syncRecordRepository;
  final ConnectivityMonitor _connectivityMonitor;
  final QueueFlattener _flattener;
  final ConflictResolver _conflictResolver;
  final DateTime Function() _clock;
  final Duration retryDelay;

  Future<SyncOutcome>? _inFlight;
  Timer? _retryTimer;

  Future<SyncOutcome> sync() {
    return _inFlight ??= _run().whenComplete(() {
      _inFlight = null;
    });
  }

  void scheduleRetry() {
    _retryTimer?.cancel();
    _retryTimer = Timer(retryDelay, () {
      unawaited(sync());
    });
  }

  Future<void> dispose() async {
    _retryTimer?.cancel();
  }

  Future<SyncOutcome> _run() async {
    if (!await _connectivityMonitor.isOnline) {
      return SyncOutcome.offline;
    }

    var failed = false;
    try {
      failed = await _uploadPending();
    } on Object {
      failed = true;
    }

    try {
      await _pullLatest();
    } on Object {
      failed = true;
    }

    if (failed) {
      scheduleRetry();
      return SyncOutcome.failure;
    }
    return SyncOutcome.success;
  }

  Future<bool> _uploadPending() async {
    final pending = _flattener.flatten(await _queueRepository.getAll());
    await _queueRepository.replaceAll(pending);

    var failed = false;
    for (final entry in pending) {
      try {
        await _upload(entry);
        await _queueRepository.remove(entry.id);
      } on Object {
        failed = true;
        await _queueRepository.enqueue(
          entry.copyWith(retryCount: entry.retryCount + 1),
        );
      }
    }
    return failed;
  }

  Future<void> _upload(SyncEntry entry) async {
    final adapter = _registry.adapterFor(entry.entityType);
    final operation = SyncOperationX.parse(entry.operation);

    switch (operation) {
      case SyncOperation.create:
        final created = await adapter.createRemote(entry.payload);
        await adapter.updateItemSync(created);
      case SyncOperation.update:
        final updated = await adapter.updateRemote(entry.payload);
        await adapter.updateItemSync(updated);
      case SyncOperation.delete:
        await adapter.deleteRemote(entry.entityId);
        await adapter.deleteLocal(entry.entityId);
    }
  }

  Future<void> _pullLatest() async {
    for (final adapter in _registry.adapters) {
      final remoteItems = await adapter.pullRemote();
      final pending = await _queueRepository.getAll();
      final pendingIds = pending
          .where((entry) => entry.entityType == adapter.entityType)
          .map((entry) => entry.entityId)
          .toSet();

      final remoteIds = <String>{};
      for (final remote in remoteItems) {
        final id = adapter.idOf(remote);
        remoteIds.add(id);
        final local = await adapter.readLocal(id);
        if (local == null) {
          await adapter.updateItemSync(remote);
          continue;
        }

        final hasPending = pendingIds.contains(id);
        final serverWins = _conflictResolver.serverWins(
          localUpdatedAt: adapter.updatedAtOf(local),
          serverUpdatedAt: adapter.updatedAtOf(remote),
        );

        if (hasPending && !serverWins) {
          continue;
        }

        await adapter.updateItemSync(remote);
        if (hasPending && serverWins) {
          await _queueRepository.removeByEntity(
            entityType: adapter.entityType,
            entityId: id,
          );
        }
      }

      for (final local in await adapter.readAllLocal()) {
        final id = adapter.idOf(local);
        if (!remoteIds.contains(id) && !pendingIds.contains(id)) {
          await adapter.deleteLocal(id);
        }
      }

      await _syncRecordRepository.save(
        SyncRecord(
          entityType: adapter.entityType,
          lastSyncedAt: _clock().toUtc(),
        ),
      );
    }
  }
}
