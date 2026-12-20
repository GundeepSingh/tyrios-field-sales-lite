import 'dart:async';

import 'package:core_sync/core_sync.dart';

import '../../domain/sync/lead_sync_ports.dart';

class LeadOutboxImpl implements LeadOutbox {
  const LeadOutboxImpl(this._outbox);

  final SyncOutbox _outbox;

  @override
  Future<void> enqueue({
    required String leadId,
    required LeadMutation mutation,
    required Map<String, dynamic> payload,
  }) {
    return _outbox.enqueue(
      entityType: 'lead',
      entityId: leadId,
      operation: switch (mutation) {
        LeadMutation.create => SyncOperation.create,
        LeadMutation.update => SyncOperation.update,
        LeadMutation.delete => SyncOperation.delete,
      },
      payload: payload,
    );
  }
}

class SyncSchedulerImpl implements SyncScheduler {
  const SyncSchedulerImpl(this._syncService);

  final SyncService _syncService;

  @override
  void schedule() {
    unawaited(_syncService.sync());
  }

  @override
  Future<bool> refresh() async {
    final outcome = await _syncService.sync();
    return outcome != SyncOutcome.failure;
  }
}

class NetworkStatusMonitorImpl implements NetworkStatusMonitor {
  const NetworkStatusMonitorImpl(this._connectivityMonitor);

  final ConnectivityMonitor _connectivityMonitor;

  @override
  Future<bool> get isOnline => _connectivityMonitor.isOnline;

  @override
  Stream<bool> get onStatusChanged => _connectivityMonitor.onStatusChanged;
}
