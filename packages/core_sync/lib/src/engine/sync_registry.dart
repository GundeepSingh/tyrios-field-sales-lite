import '../adapters/sync_entity_adapter.dart';

/// Registers syncable entities. Adding a type is one adapter plus this call.
class SyncRegistry {
  final Map<String, SyncEntityAdapter> _adapters = {};

  void register(SyncEntityAdapter adapter) {
    _adapters[adapter.entityType] = adapter;
  }

  SyncEntityAdapter adapterFor(String entityType) {
    final adapter = _adapters[entityType];
    if (adapter == null) {
      throw StateError('No sync adapter registered for $entityType');
    }
    return adapter;
  }

  Iterable<SyncEntityAdapter> get adapters => _adapters.values;
}
