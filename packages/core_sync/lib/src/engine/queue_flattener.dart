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
    SyncEntry? collapsed;

    for (final entry in group) {
      if (collapsed == null) {
        collapsed = entry;
        continue;
      }

      final retryCount = entry.retryCount > collapsed.retryCount
          ? entry.retryCount
          : collapsed.retryCount;
      final operation = SyncOperationX.parse(collapsed.operation);
      final next = SyncOperationX.parse(entry.operation);

      if (operation == SyncOperation.create && next == SyncOperation.delete) {
        collapsed = null;
        continue;
      }

      if (next == SyncOperation.delete) {
        collapsed = collapsed.copyWith(
          operation: SyncOperation.delete.wireName,
          payload: entry.payload,
          retryCount: retryCount,
        );
        continue;
      }

      collapsed = collapsed.copyWith(
        operation: operation == SyncOperation.create
            ? SyncOperation.create.wireName
            : next.wireName,
        payload: entry.payload,
        retryCount: retryCount,
      );
    }

    return collapsed;
  }
}
