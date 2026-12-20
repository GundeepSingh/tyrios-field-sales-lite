import 'package:core_common/core_common.dart';

import '../entities/lead.dart';
import '../lead_access_policy.dart';
import '../lead_actor_reader.dart';
import '../lead_mutation_exception.dart';
import '../lead_validator.dart';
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
    required LeadActorReader actorReader,
    LeadValidator validator = const LeadValidator(),
    LeadAccessPolicy accessPolicy = const LeadAccessPolicy(),
    DateTime Function()? clock,
    AppLogger logger = const AppLogger(),
  }) : _repository = repository,
       _outbox = outbox,
       _syncScheduler = syncScheduler,
       _actorReader = actorReader,
       _validator = validator,
       _accessPolicy = accessPolicy,
       _clock = clock ?? DateTime.now,
       _logger = logger;

  final LeadRepository _repository;
  final LeadOutbox _outbox;
  final SyncScheduler _syncScheduler;
  final LeadActorReader _actorReader;
  final LeadValidator _validator;
  final LeadAccessPolicy _accessPolicy;
  final DateTime Function() _clock;
  final AppLogger _logger;

  Future<Lead> call(UpdateLeadParams params) async {
    _logger.info(AppLogger.leads, 'edit start id=${params.id}');
    try {
      final existing = await _repository.getById(params.id);
      if (existing == null) {
        throw LeadMutationException('Lead ${params.id} was not found');
      }

      final updated = existing.copyWith(
        name: params.name?.trim(),
        company: params.company?.trim(),
        phone: params.phone?.trim(),
        status: params.status,
        updatedAt: _clock().toUtc(),
      );

      final validationError = _validator.validate(
        name: updated.name,
        company: updated.company,
        phone: updated.phone,
      );
      if (validationError != null) {
        throw LeadMutationException(validationError);
      }

      final actor = await _actorReader.currentActor();
      if (actor == null) {
        throw const LeadMutationException('Sign in to change leads');
      }
      if (!_accessPolicy.canChangeStatus(
        previous: existing.status,
        next: updated.status,
        isManager: actor.isManager,
      )) {
        throw const LeadMutationException(
          'Only managers are allowed to set status won/lost. Please login as a manager',
        );
      }

      await _repository.saveLocal(updated);
      _logger.info(
        AppLogger.leads,
        'edit local ok id=${updated.id} '
        'status=${leadStatusValue(existing.status)}->${leadStatusValue(updated.status)} '
        'actor=${actor.userId}',
      );
      await _outbox.enqueue(
        leadId: updated.id,
        mutation: LeadMutation.update,
        payload: leadPayload(updated),
      );
      _logger.info(AppLogger.leads, 'outbox enqueue update id=${updated.id}');
      _syncScheduler.schedule();
      _logger.info(
        AppLogger.leads,
        'sync scheduled after edit id=${updated.id}',
      );
      return updated;
    } on Object catch (error, stackTrace) {
      _logger.error(
        AppLogger.leads,
        'edit failed id=${params.id}',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}
