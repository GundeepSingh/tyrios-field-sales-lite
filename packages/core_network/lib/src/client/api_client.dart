import 'package:core_common/core_common.dart';
import 'package:dio/dio.dart';

import '../interceptors/auth_interceptor.dart';
import '../interceptors/error_mapping_interceptor.dart';
import '../interceptors/logging_interceptor.dart';
import '../interceptors/mock_api_interceptor.dart';
import '../interceptors/retry_interceptor.dart';
import '../mock/mock_api.dart';
import 'dio_config.dart';

/// Builds the shared Dio client. Interceptors are attached here, not in features.
///
/// Dio 5 runs request, response, and error interceptors in add order.
/// Auth and retry run before mapping so they still see the original status.
/// Logging sits near the end so it records the final outcome. Mock is last
/// so it receives the authorized request and can short-circuit the adapter.
Dio createDio({
  required AppConfig config,
  MockApi? mockApi,
  TokenStore? tokenStore,
  SessionExpiryNotifier? sessionExpiryNotifier,
  DioConfig dioConfig = const DioConfig(),
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.baseUrl,
      connectTimeout: dioConfig.connectTimeout,
      sendTimeout: dioConfig.sendTimeout,
      receiveTimeout: dioConfig.receiveTimeout,
      headers: const {'Content-Type': 'application/json'},
    ),
  );

  dio.interceptors.addAll([
    if (tokenStore != null)
      AuthInterceptor(
        dio: dio,
        tokenStore: tokenStore,
        sessionExpiryNotifier: sessionExpiryNotifier,
      ),
    RetryInterceptor(
      dio: dio,
      maxRetries: dioConfig.maxRetries,
      retryDelay: dioConfig.retryDelay,
    ),
    ErrorMappingInterceptor(),
    LoggingInterceptor(enabled: config.isDev),
    if (config.useMockApi && mockApi != null) MockApiInterceptor(mockApi),
  ]);

  return dio;
}
