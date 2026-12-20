import 'package:core_common/core_common.dart';
import 'package:core_storage/core_storage.dart';
import 'package:get_it/get_it.dart';

import '../connectivity/connectivity_cubit.dart';
import '../connectivity/connectivity_monitor.dart';
import '../connectivity/connectivity_plus_monitor.dart';
import '../engine/sync_coordinator.dart';
import '../engine/sync_registry.dart';
import '../engine/sync_service.dart';
import '../outbox/sync_outbox.dart';

void registerSyncModule(GetIt sl) {
  sl
    ..registerLazySingleton<ConnectivityMonitor>(ConnectivityPlusMonitor.new)
    ..registerLazySingleton<ConnectivityCubit>(
      () => ConnectivityCubit(sl<ConnectivityMonitor>()),
    )
    ..registerLazySingleton<SyncRegistry>(SyncRegistry.new)
    ..registerLazySingleton<SyncOutbox>(
      () => SyncOutbox(sl<SyncQueueRepository>()),
    )
    ..registerLazySingleton<SyncService>(
      () => SyncService(
        registry: sl(),
        queueRepository: sl(),
        syncRecordRepository: sl(),
        connectivityMonitor: sl(),
        logger: sl<AppLogger>(),
      ),
    )
    ..registerLazySingleton<SyncCoordinator>(
      () => SyncCoordinator(
        syncService: sl(),
        connectivityMonitor: sl(),
        logger: sl<AppLogger>(),
      ),
    );
}
