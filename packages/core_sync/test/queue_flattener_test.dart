import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const flattener = QueueFlattener();

  SyncEntry entry({
    required String id,
    required String operation,
    required DateTime createdAt,
    String entityId = 'lead-1',
    int retryCount = 0,
    Map<String, dynamic>? payload,
  }) {
    return SyncEntry(
      id: id,
      entityType: 'lead',
      entityId: entityId,
      operation: operation,
      payload: payload ?? {'id': entityId, 'name': id},
      createdAt: createdAt,
      retryCount: retryCount,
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
      expect(flattened.single.id, '1');
      expect(flattened.single.operation, 'create');
      expect(flattened.single.payload['name'], 'Latest');
      expect(flattened.single.createdAt, DateTime.utc(2026, 3));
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

  test('collapses updates followed by a delete into one delete', () {
    final flattened = flattener.flatten([
      entry(id: '1', operation: 'update', createdAt: DateTime.utc(2026, 3)),
      entry(
        id: '2',
        operation: 'update',
        createdAt: DateTime.utc(2026, 3, 2),
        payload: const {'id': 'lead-1', 'name': 'Edited'},
      ),
      entry(id: '3', operation: 'delete', createdAt: DateTime.utc(2026, 3, 3)),
    ]);

    expect(flattened, hasLength(1));
    expect(flattened.single.operation, 'delete');
    expect(flattened.single.id, '1');
  });

  test('drops a create, update, and delete sequence for a local-only lead', () {
    final flattened = flattener.flatten([
      entry(id: '1', operation: 'create', createdAt: DateTime.utc(2026, 3)),
      entry(
        id: '2',
        operation: 'update',
        createdAt: DateTime.utc(2026, 3, 2),
        payload: const {'id': 'lead-1', 'name': 'Edited'},
      ),
      entry(id: '3', operation: 'delete', createdAt: DateTime.utc(2026, 3, 3)),
    ]);

    expect(flattened, isEmpty);
  });

  test('keeps a later create after a local create was deleted', () {
    final flattened = flattener.flatten([
      entry(id: '1', operation: 'create', createdAt: DateTime.utc(2026, 3)),
      entry(id: '2', operation: 'delete', createdAt: DateTime.utc(2026, 3, 2)),
      entry(
        id: '3',
        operation: 'create',
        createdAt: DateTime.utc(2026, 3, 3),
        payload: const {'id': 'lead-1', 'name': 'Recreated'},
      ),
    ]);

    expect(flattened, hasLength(1));
    expect(flattened.single.id, '3');
    expect(flattened.single.operation, 'create');
    expect(flattened.single.payload['name'], 'Recreated');
  });

  test('flattens each entity independently and sorts by createdAt', () {
    final flattened = flattener.flatten([
      entry(
        id: 'b2',
        entityId: 'lead-2',
        operation: 'update',
        createdAt: DateTime.utc(2026, 3, 4),
        payload: const {'id': 'lead-2', 'name': 'Second'},
      ),
      entry(id: 'a1', operation: 'create', createdAt: DateTime.utc(2026, 3)),
      entry(
        id: 'b1',
        entityId: 'lead-2',
        operation: 'update',
        createdAt: DateTime.utc(2026, 3, 3),
      ),
      entry(
        id: 'a2',
        operation: 'update',
        createdAt: DateTime.utc(2026, 3, 2),
        payload: const {'id': 'lead-1', 'name': 'First'},
      ),
    ]);

    expect(flattened.map((item) => item.entityId), ['lead-1', 'lead-2']);
    expect(flattened.first.operation, 'create');
    expect(flattened.first.payload['name'], 'First');
    expect(flattened.last.payload['name'], 'Second');
  });

  test('keeps the highest retryCount from the collapsed group', () {
    final flattened = flattener.flatten([
      entry(
        id: '1',
        operation: 'update',
        createdAt: DateTime.utc(2026, 3),
        retryCount: 1,
      ),
      entry(
        id: '2',
        operation: 'update',
        createdAt: DateTime.utc(2026, 3, 2),
        retryCount: 4,
        payload: const {'id': 'lead-1', 'name': 'Retried'},
      ),
    ]);

    expect(flattened.single.retryCount, 4);
  });

  test('sorts unsorted rows before collapsing them', () {
    final flattened = flattener.flatten([
      entry(
        id: '2',
        operation: 'update',
        createdAt: DateTime.utc(2026, 3, 2),
        payload: const {'id': 'lead-1', 'name': 'Latest'},
      ),
      entry(id: '1', operation: 'create', createdAt: DateTime.utc(2026, 3)),
    ]);

    expect(flattened.single.operation, 'create');
    expect(flattened.single.payload['name'], 'Latest');
  });
}
