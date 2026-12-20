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
  }) : _dio = dio,
       _tokenStore = tokenStore,
       _sessionExpiryNotifier = sessionExpiryNotifier;

  static const retriedAfterRefreshKey = 'tyrios.retriedAfterRefresh';

  final Dio _dio;
  final TokenStore _tokenStore;
  final SessionExpiryNotifier? _sessionExpiryNotifier;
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

    try {
      final accessToken = await _waitForFreshToken();
      if (accessToken == null || accessToken.isEmpty) {
        handler.next(err);
        return;
      }

      final request = err.requestOptions;
      request.headers['Authorization'] = 'Bearer $accessToken';
      request.extra[retriedAfterRefreshKey] = true;
      final response = await _dio.fetch<dynamic>(request);
      handler.resolve(response);
    } on DioException catch (retryError) {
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
    } on Object {
      accessToken = null;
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
      return null;
    }

    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
    );
    final accessToken = response.data?['accessToken'] as String?;
    final nextRefreshToken = response.data?['refreshToken'] as String?;
    if (accessToken == null || nextRefreshToken == null) {
      return null;
    }

    await _tokenStore.saveTokens(
      accessToken: accessToken,
      refreshToken: nextRefreshToken,
    );
    return accessToken;
  }

  Future<void> _expireSession() async {
    await _tokenStore.clear();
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
