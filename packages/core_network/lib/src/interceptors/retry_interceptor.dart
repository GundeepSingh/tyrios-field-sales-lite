import 'package:core_common/core_common.dart';
import 'package:dio/dio.dart';

/// Retries transient failures for safe requests.
/// 401 is left to [AuthInterceptor]. Create and update calls are not retried.
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required Dio dio,
    this.maxRetries = 2,
    this.retryDelay = const Duration(milliseconds: 300),
    AppLogger logger = const AppLogger(),
  }) : _dio = dio,
       _logger = logger;

  static const retryCountKey = 'tyrios.retryCount';

  final Dio _dio;
  final AppLogger _logger;
  final int maxRetries;
  final Duration retryDelay;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final attempt = (err.requestOptions.extra[retryCountKey] as int?) ?? 0;
    if (!_shouldRetry(err) || attempt >= maxRetries) {
      handler.next(err);
      return;
    }

    final nextAttempt = attempt + 1;
    err.requestOptions.extra[retryCountKey] = nextAttempt;
    _logger.info(
      AppLogger.dio,
      'retry ${err.requestOptions.method} ${err.requestOptions.uri} '
      'attempt=$nextAttempt/$maxRetries '
      'status=${err.response?.statusCode ?? err.type.name}',
    );
    if (retryDelay > Duration.zero) {
      await Future<void>.delayed(retryDelay * nextAttempt);
    }

    try {
      final response = await _dio.fetch<dynamic>(err.requestOptions);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  bool _shouldRetry(DioException err) {
    if (!_isRetryableMethod(err.requestOptions)) {
      return false;
    }

    final statusCode = err.response?.statusCode;
    if (statusCode != null) {
      return statusCode == 500 ||
          statusCode == 502 ||
          statusCode == 503 ||
          statusCode == 504;
    }

    return err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError;
  }

  bool _isRetryableMethod(RequestOptions options) {
    final method = options.method.toUpperCase();
    if (method == 'GET' || method == 'HEAD') {
      return true;
    }

    final path = options.uri.path;
    return method == 'POST' &&
        (path.endsWith('/auth/token') || path.endsWith('/auth/refresh'));
  }
}
