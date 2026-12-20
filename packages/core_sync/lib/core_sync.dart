/// Generic local-first synchronization engine.
library;

export 'src/adapters/sync_entity_adapter.dart';
export 'src/connectivity/connectivity_cubit.dart';
export 'src/connectivity/connectivity_monitor.dart';
export 'src/di/sync_module.dart';
export 'src/engine/conflict_resolver.dart';
export 'src/engine/queue_flattener.dart';
export 'src/engine/retry_policy.dart';
export 'src/engine/sync_coordinator.dart';
export 'src/engine/sync_outcome.dart';
export 'src/engine/sync_registry.dart';
export 'src/engine/sync_service.dart';
export 'src/models/sync_operation.dart';
export 'src/outbox/sync_outbox.dart';
