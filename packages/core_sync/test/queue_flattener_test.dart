import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const flattener = QueueFlattener();

  SyncEntry entry({
    required String id,
    required String operation,
    required DateTime createdAt,
    Map<String, dynamic>? payload,
  }) {
    return SyncEntry(
      id: id,
      entityType: 'lead',
      entityId: 'lead-1',
      operation: operation,
      payload: payload ?? {'id': 'lead-1', 'name': id},
      createdAt: createdAt,
    );
  }

  test(
    'collapses create plus updates into one create with the latest payload',
    () {
      final flattened = flattener.flatten([
        entry(id: '1', operation: 'create', createdAt: DateTime.utc(2026, 3)),
        entry(
          id: '2',
          operation: 'update',
          createdAt: DateTime.utc(2026, 3, 2),
          payload: const {'id': 'lead-1', 'name': 'Latest'},
        ),
      ]);

      expect(flattened, hasLength(1));
      expect(flattened.single.operation, 'create');
      expect(flattened.single.payload['name'], 'Latest');
    },
  );

  test('drops a create that is later deleted', () {
    final flattened = flattener.flatten([
      entry(id: '1', operation: 'create', createdAt: DateTime.utc(2026, 3)),
      entry(id: '2', operation: 'delete', createdAt: DateTime.utc(2026, 3, 2)),
    ]);

    expect(flattened, isEmpty);
  });

  test('keeps only the latest update', () {
    final flattened = flattener.flatten([
      entry(id: '1', operation: 'update', createdAt: DateTime.utc(2026, 3)),
      entry(
        id: '2',
        operation: 'update',
        createdAt: DateTime.utc(2026, 3, 2),
        payload: const {'id': 'lead-1', 'name': 'Second'},
      ),
    ]);

    expect(flattened, hasLength(1));
    expect(flattened.single.operation, 'update');
    expect(flattened.single.payload['name'], 'Second');
  });
}
