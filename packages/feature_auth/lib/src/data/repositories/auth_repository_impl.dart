import 'dart:convert';

import 'package:core_common/core_common.dart';
import 'package:core_storage/core_storage.dart';

import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required TokenStore tokenStore,
    required HiveStorage hiveStorage,
  }) : _remoteDataSource = remoteDataSource,
       _tokenStore = tokenStore,
       _hiveStorage = hiveStorage;

  final AuthRemoteDataSource _remoteDataSource;
  final TokenStore _tokenStore;
  final HiveStorage _hiveStorage;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final payload = await _remoteDataSource.login(
      email: email,
      password: password,
    );
    final accessToken = payload['accessToken'] as String;
    final refreshToken = payload['refreshToken'] as String;
    await _tokenStore.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    return _sessionFromToken(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  @override
  Future<AuthSession?> restoreSession() async {
    final accessToken = await _tokenStore.readAccessToken();
    final refreshToken = await _tokenStore.readRefreshToken();
    if (accessToken == null || refreshToken == null) {
      return null;
    }
    return _sessionFromToken(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  @override
  Future<void> logout() async {
    await _tokenStore.clear();
    await _hiveStorage.clear();
  }

  AuthSession _sessionFromToken({
    required String accessToken,
    required String refreshToken,
  }) {
    final payload = _decodePayload(accessToken);
    return AuthSession(
      userId: payload['sub'] as String? ?? '',
      email: payload['email'] as String? ?? '',
      role: payload['role'] as String? ?? 'rep',
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  Map<String, dynamic> _decodePayload(String token) {
    final parts = token.split('.');
    if (parts.length != 3) {
      return <String, dynamic>{};
    }
    final normalized = base64Url.normalize(parts[1]);
    final decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)));
    return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
  }
}
