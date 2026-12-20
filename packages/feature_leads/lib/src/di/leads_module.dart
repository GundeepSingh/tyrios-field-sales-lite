import 'package:core_common/core_common.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:get_it/get_it.dart';

import '../data/datasources/lead_local_datasource.dart';
import '../data/datasources/lead_remote_datasource.dart';
import '../data/lead_actor_reader_impl.dart';
import '../data/repositories/lead_repository_impl.dart';
import '../data/sync/lead_sync_adapter.dart';
import '../data/sync/lead_sync_ports_impl.dart';
import '../domain/lead_actor.dart';
import '../domain/lead_actor_reader.dart';
import '../domain/repositories/lead_repository.dart';
import '../domain/sync/lead_sync_ports.dart';
import '../domain/usecases/create_lead_usecase.dart';
import '../domain/usecases/delete_lead_usecase.dart';
import '../domain/usecases/get_lead_usecase.dart';
import '../domain/usecases/get_leads_usecase.dart';
import '../domain/usecases/refresh_leads_usecase.dart';
import '../domain/usecases/update_lead_usecase.dart';
import '../domain/usecases/watch_lead_usecase.dart';
import '../domain/usecases/watch_leads_usecase.dart';
import '../presentation/bloc/lead_detail_bloc.dart';
import '../presentation/bloc/lead_form_bloc.dart';
import '../presentation/bloc/lead_list_bloc.dart';

void registerLeadsModule(GetIt sl) {
  sl
    ..registerLazySingleton<LeadRemoteDataSource>(
      () => LeadRemoteDataSource(sl()),
    )
    ..registerLazySingleton<LeadLocalDataSource>(
      () => LeadLocalDataSource(sl<LeadCacheRepository>()),
    )
    ..registerLazySingleton<LeadActorReader>(() => TokenLeadActorReader(sl()))
    ..registerLazySingleton<LeadRepository>(
      () => LeadRepositoryImpl(
        localDataSource: sl(),
        actorReader: sl(),
        logger: sl<AppLogger>(),
      ),
    )
    ..registerLazySingleton<LeadSyncAdapter>(
      () => LeadSyncAdapter(
        localDataSource: sl(),
        remoteDataSource: sl(),
        logger: sl<AppLogger>(),
      ),
    )
    ..registerLazySingleton<LeadOutbox>(() => LeadOutboxImpl(sl<SyncOutbox>()))
    ..registerLazySingleton<SyncScheduler>(
      () => SyncSchedulerImpl(sl<SyncService>()),
    )
    ..registerLazySingleton<NetworkStatusMonitor>(
      () => NetworkStatusMonitorImpl(sl<ConnectivityMonitor>()),
    )
    ..registerFactory<GetLeadsUseCase>(() => GetLeadsUseCase(sl()))
    ..registerFactory<GetLeadUseCase>(() => GetLeadUseCase(sl()))
    ..registerFactory<WatchLeadsUseCase>(() => WatchLeadsUseCase(sl()))
    ..registerFactory<WatchLeadUseCase>(() => WatchLeadUseCase(sl()))
    ..registerFactory<RefreshLeadsUseCase>(() => RefreshLeadsUseCase(sl()))
    ..registerFactory<CreateLeadUseCase>(
      () => CreateLeadUseCase(
        repository: sl(),
        outbox: sl(),
        syncScheduler: sl(),
        actorReader: sl(),
        logger: sl<AppLogger>(),
      ),
    )
    ..registerFactory<UpdateLeadUseCase>(
      () => UpdateLeadUseCase(
        repository: sl(),
        outbox: sl(),
        syncScheduler: sl(),
        actorReader: sl(),
        logger: sl<AppLogger>(),
      ),
    )
    ..registerFactory<DeleteLeadUseCase>(
      () => DeleteLeadUseCase(
        repository: sl(),
        outbox: sl(),
        syncScheduler: sl(),
        logger: sl<AppLogger>(),
      ),
    )
    ..registerFactory<LeadListBloc>(
      () => LeadListBloc(
        watchLeadsUseCase: sl(),
        refreshLeadsUseCase: sl(),
        networkStatusMonitor: sl(),
      ),
    )
    ..registerFactoryParam<LeadFormBloc, LeadActor, String?>(
      (actor, leadId) => LeadFormBloc(
        createLeadUseCase: sl(),
        updateLeadUseCase: sl(),
        getLeadUseCase: sl(),
        actor: actor,
        leadId: leadId,
      ),
    )
    ..registerFactoryParam<LeadDetailBloc, String, void>(
      (leadId, _) => LeadDetailBloc(
        watchLeadUseCase: sl(),
        deleteLeadUseCase: sl(),
        leadId: leadId,
      ),
    );

  sl<SyncRegistry>().register(sl<LeadSyncAdapter>());
}
