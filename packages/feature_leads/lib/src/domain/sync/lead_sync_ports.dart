enum LeadMutation { create, update, delete }

/// Domain port for the persistent outbox. Implementations live outside domain.
abstract class LeadOutbox {
  Future<void> enqueue({
    required String leadId,
    required LeadMutation mutation,
    required Map<String, dynamic> payload,
  });
}

/// Domain port that requests a background sync without waiting for it.
abstract class SyncScheduler {
  void schedule();
}
