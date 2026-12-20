import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:core_storage/core_storage.dart';
import 'package:dio/dio.dart';

import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/auth_session_model.dart';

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
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
  }) async {
    try {
      final payload = await _remoteDataSource.login(
        email: email,
        password: password,
      );
      final session = await _persist(payload);
      return Success(session);
    } on DioException catch (error) {
      return FailureResult(mapDioException(error));
    } on ApiException catch (error) {
      return FailureResult(mapApiException(error));
    } on Exception {
      return const FailureResult(AuthFailure('Unable to sign in'));
    }
  }

  @override
  Future<Result<AuthSession?>> restoreSession() async {
    try {
      final accessToken = await _tokenStore.readAccessToken();
      final refreshToken = await _tokenStore.readRefreshToken();
      if (accessToken == null || refreshToken == null) {
        return const Success(null);
      }

      if (!JwtPayload.parse(accessToken).isExpired()) {
        return Success(
          AuthSessionModel.fromTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
          ).toEntity(),
        );
      }

      final payload = await _remoteDataSource.refresh(
        refreshToken: refreshToken,
      );
      final session = await _persist(payload);
      return Success(session);
    } on DioException catch (error) {
      return _restoreFailure(mapDioException(error));
    } on ApiException catch (error) {
      return _restoreFailure(mapApiException(error));
    } on Exception {
      return const FailureResult(CacheFailure('Unable to restore session'));
    }
  }

  @override
  Future<Result<void>> logout() async {
    try {
      await _clearLocalSession();
      return const Success(null);
    } on Exception {
      return const FailureResult(CacheFailure('Unable to clear session'));
    }
  }

  Future<AuthSession> _persist(Map<String, dynamic> payload) async {
    final accessToken = payload['accessToken'] as String?;
    final refreshToken = payload['refreshToken'] as String?;
    if (accessToken == null || refreshToken == null) {
      throw const FormatException('Token payload is incomplete');
    }

    await _tokenStore.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    return AuthSessionModel.fromTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    ).toEntity();
  }

  Future<Result<AuthSession?>> _restoreFailure(Failure failure) async {
    if (failure is AuthFailure) {
      await _clearLocalSession();
      return const Success(null);
    }
    return FailureResult(failure);
  }

  Future<void> _clearLocalSession() async {
    await _tokenStore.clear();
    await _hiveStorage.clear();
  }
}
