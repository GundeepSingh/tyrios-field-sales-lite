/// Metadata for the last successful pull of one entity type.
class SyncRecord {
  const SyncRecord({required this.entityType, required this.lastSyncedAt});

  final String entityType;
  final DateTime lastSyncedAt;
}
