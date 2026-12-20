import 'package:uuid/uuid.dart';

import '../entities/lead.dart';
import '../repositories/lead_repository.dart';
import '../sync/lead_sync_ports.dart';

class CreateLeadParams {
  const CreateLeadParams({
    required this.name,
    required this.company,
    required this.phone,
    required this.assignedTo,
    this.status = LeadStatus.newLead,
  });

  final String name;
  final String company;
  final String phone;
  final String assignedTo;
  final LeadStatus status;
}

/// Writes Hive immediately, then records an outbox create with a client UUID.
class CreateLeadUseCase {
  CreateLeadUseCase({
    required LeadRepository repository,
    required LeadOutbox outbox,
    required SyncScheduler syncScheduler,
    Uuid uuid = const Uuid(),
    DateTime Function()? clock,
  }) : _repository = repository,
       _outbox = outbox,
       _syncScheduler = syncScheduler,
       _uuid = uuid,
       _clock = clock ?? DateTime.now;

  final LeadRepository _repository;
  final LeadOutbox _outbox;
  final SyncScheduler _syncScheduler;
  final Uuid _uuid;
  final DateTime Function() _clock;

  Future<Lead> call(CreateLeadParams params) async {
    final lead = Lead(
      id: _uuid.v4(),
      name: params.name,
      company: params.company,
      phone: params.phone,
      status: params.status,
      assignedTo: params.assignedTo,
      version: 1,
      updatedAt: _clock().toUtc(),
    );

    await _repository.saveLocal(lead);
    await _outbox.enqueue(
      leadId: lead.id,
      mutation: LeadMutation.create,
      payload: leadPayload(lead),
    );
    _syncScheduler.schedule();
    return lead;
  }
}

Map<String, dynamic> leadPayload(Lead lead) => {
  'id': lead.id,
  'name': lead.name,
  'company': lead.company,
  'phone': lead.phone,
  'status': switch (lead.status) {
    LeadStatus.newLead => 'new',
    LeadStatus.contacted => 'contacted',
    LeadStatus.qualified => 'qualified',
    LeadStatus.won => 'won',
    LeadStatus.lost => 'lost',
  },
  'assignedTo': lead.assignedTo,
  'version': lead.version,
  'updatedAt': lead.updatedAt.toUtc().toIso8601String(),
};
