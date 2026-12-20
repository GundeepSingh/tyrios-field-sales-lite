import 'package:dio/dio.dart';

import '../exceptions/api_exception.dart';

/// Converts leftover [DioException]s into [ApiException]s.
/// Repositories then map those exceptions to failure models.
class ErrorMappingInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.error is ApiException) {
      handler.next(err);
      return;
    }

    handler.next(err.copyWith(error: ApiException.fromDio(err)));
  }
}
