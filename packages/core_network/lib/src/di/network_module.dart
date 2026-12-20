import 'package:core_common/core_common.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../client/api_client.dart';
import '../mock/mock_api.dart';

void registerNetworkModule(GetIt sl) {
  sl
    ..registerLazySingleton<MockApi>(MockApi.new)
    ..registerLazySingleton<Dio>(
      () => createDio(
        config: sl<AppConfig>(),
        mockApi: sl<MockApi>(),
        tokenStore: sl<TokenStore>(),
        sessionExpiryNotifier: sl<SessionExpiryNotifier>(),
      ),
    );
}
