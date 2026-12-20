import 'package:get_it/get_it.dart';

import '../data/datasources/auth_remote_datasource.dart';
import '../data/repositories/auth_repository_impl.dart';
import '../domain/repositories/auth_repository.dart';
import '../domain/usecases/login_usecase.dart';
import '../domain/usecases/logout_usecase.dart';
import '../domain/usecases/restore_session_usecase.dart';
import '../presentation/bloc/auth_bloc.dart';

void registerAuthModule(GetIt sl) {
  sl
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSource(sl()),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        remoteDataSource: sl(),
        tokenStore: sl(),
        hiveStorage: sl(),
      ),
    )
    ..registerFactory<LoginUseCase>(() => LoginUseCase(sl()))
    ..registerFactory<LogoutUseCase>(() => LogoutUseCase(sl()))
    ..registerFactory<RestoreSessionUseCase>(() => RestoreSessionUseCase(sl()))
    ..registerFactory<AuthBloc>(
      () => AuthBloc(
        loginUseCase: sl(),
        logoutUseCase: sl(),
        restoreSessionUseCase: sl(),
        sessionExpiryNotifier: sl(),
      ),
    );
}
