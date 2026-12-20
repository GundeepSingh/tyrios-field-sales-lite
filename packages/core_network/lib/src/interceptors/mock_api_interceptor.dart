import 'package:dio/dio.dart';

import '../mock/mock_api.dart';

/// Short-circuits Dio and serves the in-memory mock backend.
class MockApiInterceptor extends Interceptor {
  MockApiInterceptor(this._mockApi);

  final MockApi _mockApi;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final response = _mockApi.handle(
      method: options.method,
      path: options.uri.path,
      query: options.queryParameters,
      body: options.data,
      authorization: _authorizationHeader(options),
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

  String? _authorizationHeader(RequestOptions options) {
    for (final entry in options.headers.entries) {
      if (entry.key.toLowerCase() == 'authorization') {
        return entry.value?.toString();
      }
    }
    return null;
  }
}
