import 'dart:async';

import 'package:core_common/core_common.dart';
import 'package:dio/dio.dart';

/// Attaches the access token, refreshes once on HTTP 401, and queues the rest.
///
/// Concurrent 401s share one refresh call. Requests that arrive while a refresh
/// is in flight wait for the new token, then continue. A failed refresh clears
/// tokens and notifies [SessionExpiryNotifier] so the app can log out.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required Dio dio,
    required TokenStore tokenStore,
    SessionExpiryNotifier? sessionExpiryNotifier,
    AppLogger logger = const AppLogger(),
  }) : _dio = dio,
       _tokenStore = tokenStore,
       _sessionExpiryNotifier = sessionExpiryNotifier,
       _logger = logger;

  static const retriedAfterRefreshKey = 'tyrios.retriedAfterRefresh';

  final Dio _dio;
  final TokenStore _tokenStore;
  final SessionExpiryNotifier? _sessionExpiryNotifier;
  final AppLogger _logger;
  final List<Completer<String?>> _refreshWaiters = [];
  Future<void>? _refreshInFlight;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_isAuthPath(options.uri.path)) {
      handler.next(options);
      return;
    }

    if (_refreshInFlight != null) {
      _logger.info(
        AppLogger.auth,
        'refresh in flight, waiting ${options.method} ${options.uri}',
      );
      final token = await _waitForFreshToken();
      if (token == null || token.isEmpty) {
        handler.reject(_unauthorized(options), true);
        return;
      }
      options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
      return;
    }

    final accessToken = await _tokenStore.readAccessToken();
    if (accessToken != null && accessToken.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final alreadyRetried =
        err.requestOptions.extra[retriedAfterRefreshKey] == true;

    if (statusCode != 401 ||
        alreadyRetried ||
        _isAuthPath(err.requestOptions.uri.path)) {
      handler.next(err);
      return;
    }

    _logger.info(
      AppLogger.auth,
      '401 ${err.requestOptions.method} ${err.requestOptions.uri}, '
      'refreshing access token',
    );

    try {
      final accessToken = await _waitForFreshToken();
      if (accessToken == null || accessToken.isEmpty) {
        _logger.error(
          AppLogger.auth,
          'refresh failed, not retrying ${err.requestOptions.method} '
          '${err.requestOptions.uri}',
        );
        handler.next(err);
        return;
      }

      final request = err.requestOptions;
      request.headers['Authorization'] = 'Bearer $accessToken';
      request.extra[retriedAfterRefreshKey] = true;
      _logger.info(
        AppLogger.auth,
        'retrying ${request.method} ${request.uri} after refresh',
      );
      final response = await _dio.fetch<dynamic>(request);
      _logger.info(
        AppLogger.auth,
        'retry succeeded ${request.method} ${request.uri} '
        'status=${response.statusCode}',
      );
      handler.resolve(response);
    } on DioException catch (retryError) {
      _logger.error(
        AppLogger.auth,
        'retry failed ${err.requestOptions.method} ${err.requestOptions.uri}',
        error: retryError,
      );
      handler.next(retryError);
    }
  }

  Future<String?> _waitForFreshToken() {
    final waiter = Completer<String?>();
    _refreshWaiters.add(waiter);
    _refreshInFlight ??= _refreshAndReleaseQueue();
    return waiter.future;
  }

  Future<void> _refreshAndReleaseQueue() async {
    String? accessToken;
    try {
      accessToken = await _performRefresh();
    } on Object catch (error, stackTrace) {
      accessToken = null;
      _logger.error(
        AppLogger.auth,
        'refresh failed',
        error: error,
        stackTrace: stackTrace,
      );
    }

    if (accessToken == null) {
      await _expireSession();
    }

    final waiters = List<Completer<String?>>.of(_refreshWaiters);
    _refreshWaiters.clear();
    _refreshInFlight = null;
    for (final waiter in waiters) {
      if (!waiter.isCompleted) {
        waiter.complete(accessToken);
      }
    }
  }

  Future<String?> _performRefresh() async {
    final refreshToken = await _tokenStore.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      _logger.error(AppLogger.auth, 'refresh skipped, no refresh token');
      return null;
    }

    _logger.info(AppLogger.auth, 'refresh start');
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
    );
    final accessToken = response.data?['accessToken'] as String?;
    final nextRefreshToken = response.data?['refreshToken'] as String?;
    if (accessToken == null || nextRefreshToken == null) {
      _logger.error(AppLogger.auth, 'refresh failed, token payload incomplete');
      return null;
    }

    await _tokenStore.saveTokens(
      accessToken: accessToken,
      refreshToken: nextRefreshToken,
    );
    _logger.info(AppLogger.auth, 'refresh succeeded, tokens rotated');
    return accessToken;
  }

  Future<void> _expireSession() async {
    await _tokenStore.clear();
    _logger.error(AppLogger.auth, 'session expired, clearing tokens');
    _sessionExpiryNotifier?.notifyExpired();
  }

  DioException _unauthorized(RequestOptions options) {
    return DioException(
      requestOptions: options,
      response: Response<dynamic>(
        requestOptions: options,
        statusCode: 401,
        data: const {'message': 'Unauthorized'},
      ),
      type: DioExceptionType.badResponse,
    );
  }

  bool _isAuthPath(String path) {
    return path.endsWith('/auth/token') || path.endsWith('/auth/refresh');
  }
}
