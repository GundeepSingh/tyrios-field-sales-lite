import 'package:get_it/get_it.dart';

import '../data/datasources/lead_local_datasource.dart';
import '../data/datasources/lead_remote_datasource.dart';
import '../data/repositories/lead_repository_impl.dart';
import '../domain/repositories/lead_repository.dart';
import '../domain/usecases/get_leads_usecase.dart';
import '../presentation/bloc/lead_list_bloc.dart';

void registerLeadsModule(GetIt sl) {
  sl
    ..registerLazySingleton<LeadRemoteDataSource>(
      () => LeadRemoteDataSource(sl()),
    )
    ..registerLazySingleton<LeadLocalDataSource>(
      () => LeadLocalDataSource(sl()),
    )
    ..registerLazySingleton<LeadRepository>(
      () => LeadRepositoryImpl(
        remoteDataSource: sl(),
        localDataSource: sl(),
        tokenStore: sl(),
      ),
    )
    ..registerFactory<GetLeadsUseCase>(() => GetLeadsUseCase(sl()))
    ..registerFactory<LeadListBloc>(() => LeadListBloc(getLeadsUseCase: sl()));
}
