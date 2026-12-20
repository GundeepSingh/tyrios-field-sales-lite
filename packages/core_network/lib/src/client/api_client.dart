import 'package:core_common/core_common.dart';
import 'package:dio/dio.dart';

import '../interceptors/mock_api_interceptor.dart';
import '../mock/mock_api.dart';

/// Builds the shared Dio client. Interceptors are attached here, not in features.
Dio createDio({required AppConfig config, MockApi? mockApi}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: const {'Content-Type': 'application/json'},
    ),
  );

  if (config.useMockApi && mockApi != null) {
    dio.interceptors.add(MockApiInterceptor(mockApi));
  }

  return dio;
}
