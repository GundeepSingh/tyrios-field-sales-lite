import 'package:core_common/core_common.dart';

import '../repositories/lead_repository.dart';
import '../sync/lead_sync_ports.dart';

/// Deletes from Hive immediately, then records an outbox delete.
class DeleteLeadUseCase {
  const DeleteLeadUseCase({
    required LeadRepository repository,
    required LeadOutbox outbox,
    required SyncScheduler syncScheduler,
    AppLogger logger = const AppLogger(),
  }) : _repository = repository,
       _outbox = outbox,
       _syncScheduler = syncScheduler,
       _logger = logger;

  final LeadRepository _repository;
  final LeadOutbox _outbox;
  final SyncScheduler _syncScheduler;
  final AppLogger _logger;

  Future<void> call(String id) async {
    _logger.info(AppLogger.leads, 'delete start id=$id');
    try {
      final existing = await _repository.getById(id);
      await _repository.deleteLocal(id);
      _logger.info(
        AppLogger.leads,
        'delete local ok id=$id existed=${existing != null}',
      );
      await _outbox.enqueue(
        leadId: id,
        mutation: LeadMutation.delete,
        payload: {
          'id': id,
          'updatedAt': (existing?.updatedAt ?? DateTime.now().toUtc())
              .toIso8601String(),
        },
      );
      _logger.info(AppLogger.leads, 'outbox enqueue delete id=$id');
      _syncScheduler.schedule();
      _logger.info(AppLogger.leads, 'sync scheduled after delete id=$id');
    } on Object catch (error, stackTrace) {
      _logger.error(
        AppLogger.leads,
        'delete failed id=$id',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}
