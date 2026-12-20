import 'package:core_common/core_common.dart';
import 'package:uuid/uuid.dart';

import '../entities/lead.dart';
import '../lead_access_policy.dart';
import '../lead_actor_reader.dart';
import '../lead_mutation_exception.dart';
import '../lead_validator.dart';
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
    required LeadActorReader actorReader,
    LeadValidator validator = const LeadValidator(),
    LeadAccessPolicy accessPolicy = const LeadAccessPolicy(),
    Uuid uuid = const Uuid(),
    DateTime Function()? clock,
    AppLogger logger = const AppLogger(),
  }) : _repository = repository,
       _outbox = outbox,
       _syncScheduler = syncScheduler,
       _actorReader = actorReader,
       _validator = validator,
       _accessPolicy = accessPolicy,
       _uuid = uuid,
       _clock = clock ?? DateTime.now,
       _logger = logger;

  final LeadRepository _repository;
  final LeadOutbox _outbox;
  final SyncScheduler _syncScheduler;
  final LeadActorReader _actorReader;
  final LeadValidator _validator;
  final LeadAccessPolicy _accessPolicy;
  final Uuid _uuid;
  final DateTime Function() _clock;
  final AppLogger _logger;

  Future<Lead> call(CreateLeadParams params) async {
    _logger.info(
      AppLogger.leads,
      'save start name=${params.name.trim()} status=${leadStatusValue(params.status)}',
    );
    try {
      final validationError = _validator.validate(
        name: params.name,
        company: params.company,
        phone: params.phone,
      );
      if (validationError != null) {
        throw LeadMutationException(validationError);
      }

      final actor = await _actorReader.currentActor();
      if (actor == null) {
        throw const LeadMutationException('Sign in to change leads');
      }
      if (!_accessPolicy.canChangeStatus(
        next: params.status,
        isManager: actor.isManager,
      )) {
        throw const LeadMutationException(
          'Only managers are allowed to set status won/lost. Please login as a manager',
        );
      }

      final lead = Lead(
        id: _uuid.v4(),
        name: params.name.trim(),
        company: params.company.trim(),
        phone: params.phone.trim(),
        status: params.status,
        assignedTo: params.assignedTo,
        version: 1,
        updatedAt: _clock().toUtc(),
      );

      await _repository.saveLocal(lead);
      _logger.info(
        AppLogger.leads,
        'save local ok id=${lead.id} status=${leadStatusValue(lead.status)} actor=${actor.userId}',
      );
      await _outbox.enqueue(
        leadId: lead.id,
        mutation: LeadMutation.create,
        payload: leadPayload(lead),
      );
      _logger.info(AppLogger.leads, 'outbox enqueue create id=${lead.id}');
      _syncScheduler.schedule();
      _logger.info(AppLogger.leads, 'sync scheduled after save id=${lead.id}');
      return lead;
    } on Object catch (error, stackTrace) {
      _logger.error(
        AppLogger.leads,
        'save failed name=${params.name.trim()}',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}

String leadStatusValue(LeadStatus status) => switch (status) {
  LeadStatus.newLead => 'new',
  LeadStatus.contacted => 'contacted',
  LeadStatus.qualified => 'qualified',
  LeadStatus.won => 'won',
  LeadStatus.lost => 'lost',
};

Map<String, dynamic> leadPayload(Lead lead) => {
  'id': lead.id,
  'name': lead.name,
  'company': lead.company,
  'phone': lead.phone,
  'status': leadStatusValue(lead.status),
  'assignedTo': lead.assignedTo,
  'version': lead.version,
  'updatedAt': lead.updatedAt.toUtc().toIso8601String(),
};
