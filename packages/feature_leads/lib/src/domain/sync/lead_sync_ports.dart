enum LeadMutation { create, update, delete }

/// Domain port for the persistent outbox. Implementations live outside domain.
abstract class LeadOutbox {
  Future<void> enqueue({
    required String leadId,
    required LeadMutation mutation,
    required Map<String, dynamic> payload,
  });
}

/// Domain port that requests synchronization.
abstract class SyncScheduler {
  void schedule();

  /// Runs a sync cycle and reports whether the cache can be trusted as current.
  Future<bool> refresh();
}

/// Domain port for online/offline status. UI never talks to plugins directly.
abstract class NetworkStatusMonitor {
  Future<bool> get isOnline;

  Stream<bool> get onStatusChanged;
}
