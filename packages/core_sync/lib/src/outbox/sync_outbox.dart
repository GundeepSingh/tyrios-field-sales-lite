import 'package:core_storage/core_storage.dart';
import 'package:uuid/uuid.dart';

import '../models/sync_operation.dart';

/// Records user mutations. Server pulls and updateItemSync never use this.
class SyncOutbox {
  SyncOutbox(
    this._queue, {
    DateTime Function()? clock,
    String Function()? idFactory,
  }) : _clock = clock ?? DateTime.now,
       _idFactory = idFactory ?? const Uuid().v4;

  final SyncQueueRepository _queue;
  final DateTime Function() _clock;
  final String Function() _idFactory;

  Future<void> enqueue({
    required String entityType,
    required String entityId,
    required SyncOperation operation,
    required Map<String, dynamic> payload,
  }) {
    return _queue.enqueue(
      SyncEntry(
        id: _idFactory(),
        entityType: entityType,
        entityId: entityId,
        operation: operation.wireName,
        payload: payload,
        createdAt: _clock().toUtc(),
      ),
    );
  }
}
