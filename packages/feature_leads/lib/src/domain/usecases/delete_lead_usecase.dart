import '../repositories/lead_repository.dart';
import '../sync/lead_sync_ports.dart';

/// Deletes from Hive immediately, then records an outbox delete.
class DeleteLeadUseCase {
  const DeleteLeadUseCase({
    required LeadRepository repository,
    required LeadOutbox outbox,
    required SyncScheduler syncScheduler,
  }) : _repository = repository,
       _outbox = outbox,
       _syncScheduler = syncScheduler;

  final LeadRepository _repository;
  final LeadOutbox _outbox;
  final SyncScheduler _syncScheduler;

  Future<void> call(String id) async {
    final existing = await _repository.getById(id);
    await _repository.deleteLocal(id);
    await _outbox.enqueue(
      leadId: id,
      mutation: LeadMutation.delete,
      payload: {
        'id': id,
        'updatedAt': (existing?.updatedAt ?? DateTime.now().toUtc())
            .toIso8601String(),
      },
    );
    _syncScheduler.schedule();
  }
}
