import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:feature_auth/feature_auth.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:get_it/get_it.dart';

final GetIt sl = GetIt.instance;

/// Composition root. Features never register each other.
Future<void> configureDependencies({
  AppConfig config = const AppConfig(
    flavor: AppFlavor.dev,
    baseUrl: 'https://mock.tyrios.local',
  ),
  String? hivePath,
  ConnectivityMonitor? connectivityMonitor,
}) async {
  if (sl.isRegistered<AppConfig>()) {
    if (sl.isRegistered<SyncCoordinator>()) {
      await sl<SyncCoordinator>().dispose();
    }
    if (sl.isRegistered<ConnectivityCubit>()) {
      await sl<ConnectivityCubit>().close();
    }
    if (sl.isRegistered<SessionExpiryNotifier>()) {
      await sl<SessionExpiryNotifier>().dispose();
    }
    await sl.reset();
  }

  sl.registerSingleton<AppConfig>(config);
  sl.registerLazySingleton<SessionExpiryNotifier>(SessionExpiryNotifier.new);
  await registerStorageModule(sl, hivePath: hivePath);
  registerNetworkModule(sl);
  registerSyncModule(sl);
  if (connectivityMonitor != null) {
    sl.unregister<ConnectivityMonitor>();
    sl.registerSingleton<ConnectivityMonitor>(connectivityMonitor);
    sl.unregister<ConnectivityCubit>();
    sl.registerLazySingleton<ConnectivityCubit>(
      () => ConnectivityCubit(connectivityMonitor),
    );
  }
  registerAuthModule(sl);
  registerLeadsModule(sl);
}
