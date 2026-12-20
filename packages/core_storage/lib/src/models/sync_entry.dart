/// Persistent outbox row for one pending local mutation.
class SyncEntry {
  const SyncEntry({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.createdAt,
    this.retryCount = 0,
  });

  final String id;
  final String entityType;
  final String entityId;
  final String operation;
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  final int retryCount;

  SyncEntry copyWith({
    String? operation,
    Map<String, dynamic>? payload,
    int? retryCount,
  }) {
    return SyncEntry(
      id: id,
      entityType: entityType,
      entityId: entityId,
      operation: operation ?? this.operation,
      payload: payload ?? this.payload,
      createdAt: createdAt,
      retryCount: retryCount ?? this.retryCount,
    );
  }
}
