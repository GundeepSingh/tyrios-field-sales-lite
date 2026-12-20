import 'package:core_common/core_common.dart';
import 'package:dio/dio.dart';

/// Attaches the access token and refreshes it once on HTTP 401.
/// Concurrent 401s share one in-flight refresh. Auth endpoints are skipped.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required Dio dio, required TokenStore tokenStore})
    : _dio = dio,
      _tokenStore = tokenStore;

  static const retriedAfterRefreshKey = 'tyrios.retriedAfterRefresh';

  final Dio _dio;
  final TokenStore _tokenStore;
  Future<String?>? _refreshInFlight;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_isAuthPath(options.uri.path)) {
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
      final requestToken = _bearerToken(err.requestOptions);
      final storedToken = await _tokenStore.readAccessToken();
      final accessToken =
          storedToken != null &&
              storedToken.isNotEmpty &&
              storedToken != requestToken
          ? storedToken
          : await _refreshAccessToken();
      if (accessToken == null) {
        handler.next(err);
        return;
      }

      final request = err.requestOptions;
      request.headers['Authorization'] = 'Bearer $accessToken';
      request.extra[retriedAfterRefreshKey] = true;
      final response = await _dio.fetch<dynamic>(request);
      handler.resolve(response);
    } on DioException catch (refreshError) {
      handler.next(refreshError);
    }
  }

  String? _bearerToken(RequestOptions options) {
    final header = options.headers['Authorization']?.toString();
    if (header == null || !header.startsWith('Bearer ')) {
      return null;
    }
    return header.substring(7);
  }

  Future<String?> _refreshAccessToken() {
    return _refreshInFlight ??= _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
  }

  Future<String?> _performRefresh() async {
    final refreshToken = await _tokenStore.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await _tokenStore.clear();
      return null;
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final accessToken = response.data?['accessToken'] as String?;
      final nextRefreshToken = response.data?['refreshToken'] as String?;
      if (accessToken == null || nextRefreshToken == null) {
        await _tokenStore.clear();
        return null;
      }

      await _tokenStore.saveTokens(
        accessToken: accessToken,
        refreshToken: nextRefreshToken,
      );
      return accessToken;
    } on DioException {
      await _tokenStore.clear();
      rethrow;
    }
  }

  bool _isAuthPath(String path) {
    return path.endsWith('/auth/token') || path.endsWith('/auth/refresh');
  }
}
