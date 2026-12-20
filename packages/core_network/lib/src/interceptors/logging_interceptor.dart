import 'package:core_common/core_common.dart';
import 'package:dio/dio.dart';

/// Logs method, path, status, and duration.
/// Secrets in headers and bodies are redacted. Disabled outside development.
class LoggingInterceptor extends Interceptor {
  LoggingInterceptor({
    required this.enabled,
    AppLogger logger = const AppLogger(),
  }) : _logger = logger;

  static const _startedAtKey = 'tyrios.startedAt';

  final bool enabled;
  final AppLogger _logger;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (enabled) {
      options.extra[_startedAtKey] = DateTime.now();
      _logger.info(
        AppLogger.dio,
        '--> ${options.method} ${options.uri}\n'
        'headers: ${_redact(options.headers)}\n'
        'body: ${_redact(options.data)}',
      );
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    if (enabled) {
      _logger.info(
        AppLogger.dio,
        '<-- ${response.statusCode} ${response.requestOptions.method} '
        '${response.requestOptions.uri} (${_elapsed(response.requestOptions)})',
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (enabled) {
      final statusCode = err.response?.statusCode;
      _logger.error(
        AppLogger.dio,
        '<-- ${statusCode ?? 'ERR'} ${err.requestOptions.method} '
        '${err.requestOptions.uri} (${_elapsed(err.requestOptions)}) '
        '${err.error ?? err.message}',
        error: err,
      );
    }
    handler.next(err);
  }

  String _elapsed(RequestOptions options) {
    final startedAt = options.extra[_startedAtKey];
    if (startedAt is! DateTime) {
      return 'n/a';
    }
    return '${DateTime.now().difference(startedAt).inMilliseconds}ms';
  }

  Object? _redact(Object? value) {
    if (value is Map) {
      return value.map((key, nested) {
        final name = '$key'.toLowerCase();
        if (name.contains('authorization') ||
            name.contains('password') ||
            name.contains('token')) {
          return MapEntry(key, '***');
        }
        return MapEntry(key, _redact(nested));
      });
    }
    if (value is List) {
      return value.map(_redact).toList();
    }
    return value;
  }
}
