import 'package:dio/dio.dart';

import '../mock/mock_api.dart';

/// Routes Dio traffic to the in-memory mock API.
class MockApiInterceptor extends Interceptor {
  MockApiInterceptor(this._mockApi);

  final MockApi _mockApi;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final response = _mockApi.handle(
      method: options.method,
      path: options.path,
      query: options.queryParameters,
      body: options.data,
      authorization: options.headers['Authorization'] as String?,
    );

    final dioResponse = Response<dynamic>(
      requestOptions: options,
      statusCode: response.statusCode,
      data: response.body,
    );

    if (response.statusCode >= 400) {
      handler.reject(
        DioException(
          requestOptions: options,
          response: dioResponse,
          type: DioExceptionType.badResponse,
        ),
      );
      return;
    }

    handler.resolve(dioResponse);
  }
}
