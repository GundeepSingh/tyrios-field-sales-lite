import 'package:core_storage/core_storage.dart';

import '../models/sync_operation.dart';

/// Collapses redundant outbox rows for the same entity before upload.
class QueueFlattener {
  const QueueFlattener();

  List<SyncEntry> flatten(List<SyncEntry> entries) {
    final grouped = <String, List<SyncEntry>>{};
    for (final entry in entries) {
      final key = '${entry.entityType}:${entry.entityId}';
      grouped.putIfAbsent(key, () => []).add(entry);
    }

    final flattened = <SyncEntry>[];
    for (final group in grouped.values) {
      group.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      final collapsed = _collapse(group);
      if (collapsed != null) {
        flattened.add(collapsed);
      }
    }

    flattened.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return flattened;
  }

  SyncEntry? _collapse(List<SyncEntry> group) {
    var operation = SyncOperationX.parse(group.first.operation);
    var payload = group.first.payload;
    var retryCount = group.first.retryCount;
    final id = group.first.id;
    final createdAt = group.first.createdAt;

    for (final entry in group.skip(1)) {
      final next = SyncOperationX.parse(entry.operation);
      retryCount = entry.retryCount > retryCount
          ? entry.retryCount
          : retryCount;
      if (operation == SyncOperation.create && next == SyncOperation.delete) {
        return null;
      }
      if (next == SyncOperation.delete) {
        operation = SyncOperation.delete;
        payload = entry.payload;
        continue;
      }
      payload = entry.payload;
      if (operation != SyncOperation.create) {
        operation = next;
      }
    }

    return SyncEntry(
      id: id,
      entityType: group.first.entityType,
      entityId: group.first.entityId,
      operation: operation.wireName,
      payload: payload,
      createdAt: createdAt,
      retryCount: retryCount,
    );
  }
}
