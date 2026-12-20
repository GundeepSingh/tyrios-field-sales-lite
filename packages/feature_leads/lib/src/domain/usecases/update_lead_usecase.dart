import '../entities/lead.dart';
import '../repositories/lead_repository.dart';
import '../sync/lead_sync_ports.dart';
import 'create_lead_usecase.dart';

class UpdateLeadParams {
  const UpdateLeadParams({
    required this.id,
    this.name,
    this.company,
    this.phone,
    this.status,
  });

  final String id;
  final String? name;
  final String? company;
  final String? phone;
  final LeadStatus? status;
}

/// Writes Hive immediately, then records an outbox update.
class UpdateLeadUseCase {
  UpdateLeadUseCase({
    required LeadRepository repository,
    required LeadOutbox outbox,
    required SyncScheduler syncScheduler,
    DateTime Function()? clock,
  }) : _repository = repository,
       _outbox = outbox,
       _syncScheduler = syncScheduler,
       _clock = clock ?? DateTime.now;

  final LeadRepository _repository;
  final LeadOutbox _outbox;
  final SyncScheduler _syncScheduler;
  final DateTime Function() _clock;

  Future<Lead> call(UpdateLeadParams params) async {
    final existing = await _repository.getById(params.id);
    if (existing == null) {
      throw StateError('Lead ${params.id} was not found');
    }

    final updated = existing.copyWith(
      name: params.name,
      company: params.company,
      phone: params.phone,
      status: params.status,
      updatedAt: _clock().toUtc(),
    );

    await _repository.saveLocal(updated);
    await _outbox.enqueue(
      leadId: updated.id,
      mutation: LeadMutation.update,
      payload: leadPayload(updated),
    );
    _syncScheduler.schedule();
    return updated;
  }
}
