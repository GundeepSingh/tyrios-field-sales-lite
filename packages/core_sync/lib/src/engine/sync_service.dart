import 'dart:async';

import 'package:core_common/core_common.dart';
import 'package:core_storage/core_storage.dart';

import '../connectivity/connectivity_monitor.dart';
import '../models/sync_operation.dart';
import 'conflict_resolver.dart';
import 'queue_flattener.dart';
import 'retry_policy.dart';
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
    RetryPolicy retryPolicy = const RetryPolicy(),
    DateTime Function()? clock,
    AppLogger logger = const AppLogger(),
  }) : _registry = registry,
       _queueRepository = queueRepository,
       _syncRecordRepository = syncRecordRepository,
       _connectivityMonitor = connectivityMonitor,
       _flattener = flattener,
       _conflictResolver = conflictResolver,
       _retryPolicy = retryPolicy,
       _clock = clock ?? DateTime.now,
       _logger = logger;

  final SyncRegistry _registry;
  final SyncQueueRepository _queueRepository;
  final SyncRecordRepository _syncRecordRepository;
  final ConnectivityMonitor _connectivityMonitor;
  final QueueFlattener _flattener;
  final ConflictResolver _conflictResolver;
  final RetryPolicy _retryPolicy;
  final DateTime Function() _clock;
  final AppLogger _logger;

  Future<SyncOutcome>? _inFlight;
  Timer? _retryTimer;
  int _retryAttempt = 0;

  Future<SyncOutcome> sync() {
    _retryTimer?.cancel();
    return _inFlight ??= _run().whenComplete(() {
      _inFlight = null;
    });
  }

  void scheduleRetry() {
    _retryTimer?.cancel();
    _retryAttempt += 1;
    final delay = _retryPolicy.delayForAttempt(_retryAttempt);
    _logger.info(
      AppLogger.sync,
      'retry scheduled attempt=$_retryAttempt delayMs=${delay.inMilliseconds}',
    );
    _retryTimer = Timer(delay, () {
      unawaited(sync());
    });
  }

  void cancelRetry() {
    if (_retryTimer != null || _retryAttempt > 0) {
      _logger.info(AppLogger.sync, 'retry cancelled attempt=$_retryAttempt');
    }
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryAttempt = 0;
  }

  Future<void> dispose() async {
    cancelRetry();
  }

  Future<SyncOutcome> _run() async {
    final online = await _connectivityMonitor.isOnline;
    if (!online) {
      _logger.info(AppLogger.sync, 'sync skipped reason=offline');
      return SyncOutcome.offline;
    }

    final queued = await _queueRepository.getAll();
    _logger.info(AppLogger.sync, 'sync start pending=${queued.length}');

    var failed = false;
    try {
      failed = await _uploadPending();
    } on Object catch (error, stackTrace) {
      failed = true;
      _logger.error(
        AppLogger.sync,
        'upload crashed',
        error: error,
        stackTrace: stackTrace,
      );
    }

    try {
      await _pullLatest();
    } on Object catch (error, stackTrace) {
      failed = true;
      _logger.error(
        AppLogger.sync,
        'pull crashed',
        error: error,
        stackTrace: stackTrace,
      );
    }

    if (failed) {
      _logger.error(AppLogger.sync, 'sync finished outcome=failure');
      scheduleRetry();
      return SyncOutcome.failure;
    }

    _retryAttempt = 0;
    _logger.info(AppLogger.sync, 'sync finished outcome=success');
    return SyncOutcome.success;
  }

  Future<bool> _uploadPending() async {
    final raw = await _queueRepository.getAll();
    final pending = _flattener.flatten(raw);
    await _queueRepository.replaceAll(pending);
    _logger.info(
      AppLogger.sync,
      'queue flattened before=${raw.length} after=${pending.length}',
    );

    var failed = false;
    for (final entry in pending) {
      try {
        _logger.info(
          AppLogger.sync,
          'upload start op=${entry.operation} entity=${entry.entityType} '
          'id=${entry.entityId} retry=${entry.retryCount}',
        );
        await _upload(entry);
        await _queueRepository.remove(entry.id);
        _logger.info(
          AppLogger.sync,
          'upload ok op=${entry.operation} entity=${entry.entityType} '
          'id=${entry.entityId}',
        );
      } on Object catch (error, stackTrace) {
        failed = true;
        final nextRetry = entry.retryCount + 1;
        await _queueRepository.enqueue(entry.copyWith(retryCount: nextRetry));
        _logger.error(
          AppLogger.sync,
          'upload failed op=${entry.operation} entity=${entry.entityType} '
          'id=${entry.entityId} retry=$nextRetry',
          error: error,
          stackTrace: stackTrace,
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

      _logger.info(
        AppLogger.sync,
        'pull start entity=${adapter.entityType} remote=${remoteItems.length} '
        'pending=${pendingIds.length}',
      );

      var inserted = 0;
      var applied = 0;
      var keptLocal = 0;
      var droppedPending = 0;
      var removedLocal = 0;

      final remoteIds = <String>{};
      for (final remote in remoteItems) {
        final id = adapter.idOf(remote);
        remoteIds.add(id);
        final local = await adapter.readLocal(id);
        if (local == null) {
          await adapter.updateItemSync(remote);
          inserted += 1;
          continue;
        }

        final hasPending = pendingIds.contains(id);
        final serverWins = _conflictResolver.serverWins(
          localUpdatedAt: adapter.updatedAtOf(local),
          serverUpdatedAt: adapter.updatedAtOf(remote),
        );

        if (hasPending && !serverWins) {
          keptLocal += 1;
          _logger.info(
            AppLogger.sync,
            'pull keep local entity=${adapter.entityType} id=$id pending=true',
          );
          continue;
        }

        await adapter.updateItemSync(remote);
        applied += 1;
        if (hasPending && serverWins) {
          await _queueRepository.removeByEntity(
            entityType: adapter.entityType,
            entityId: id,
          );
          droppedPending += 1;
          _logger.info(
            AppLogger.sync,
            'pull server wins entity=${adapter.entityType} id=$id droppedPending=true',
          );
        }
      }

      for (final local in await adapter.readAllLocal()) {
        final id = adapter.idOf(local);
        if (!remoteIds.contains(id) && !pendingIds.contains(id)) {
          await adapter.deleteLocal(id);
          removedLocal += 1;
          _logger.info(
            AppLogger.sync,
            'pull removed missing remote entity=${adapter.entityType} id=$id',
          );
        }
      }

      await _syncRecordRepository.save(
        SyncRecord(
          entityType: adapter.entityType,
          lastSyncedAt: _clock().toUtc(),
        ),
      );
      _logger.info(
        AppLogger.sync,
        'pull done entity=${adapter.entityType} inserted=$inserted '
        'applied=$applied keptLocal=$keptLocal droppedPending=$droppedPending '
        'removedLocal=$removedLocal',
      );
    }
  }
}
