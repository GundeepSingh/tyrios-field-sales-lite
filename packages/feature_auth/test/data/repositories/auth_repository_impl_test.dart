import 'package:core_common/core_common.dart';
import 'package:core_storage/core_storage.dart';
import 'package:dio/dio.dart';
import 'package:feature_auth/src/data/datasources/auth_remote_datasource.dart';
import 'package:feature_auth/src/data/repositories/auth_repository_impl.dart';
import 'package:feature_auth/src/domain/entities/auth_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/jwt_fixture.dart';

class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class MockTokenStore extends Mock implements TokenStore {}

class MockHiveStorage extends Mock implements HiveStorage {}

void main() {
  late MockAuthRemoteDataSource remote;
  late MockTokenStore tokenStore;
  late MockHiveStorage hiveStorage;
  late AuthRepositoryImpl repository;

  final futureExp =
      DateTime.now()
          .toUtc()
          .add(const Duration(hours: 1))
          .millisecondsSinceEpoch ~/
      1000;
  final pastExp =
      DateTime.now()
          .toUtc()
          .subtract(const Duration(minutes: 1))
          .millisecondsSinceEpoch ~/
      1000;

  setUp(() {
    remote = MockAuthRemoteDataSource();
    tokenStore = MockTokenStore();
    hiveStorage = MockHiveStorage();
    repository = AuthRepositoryImpl(
      remoteDataSource: remote,
      tokenStore: tokenStore,
      hiveStorage: hiveStorage,
    );

    when(
      () => tokenStore.saveTokens(
        accessToken: any(named: 'accessToken'),
        refreshToken: any(named: 'refreshToken'),
      ),
    ).thenAnswer((_) async {});
    when(tokenStore.clear).thenAnswer((_) async {});
    when(hiveStorage.clear).thenAnswer((_) async {});
  });

  test('login persists tokens and returns a decoded session', () async {
    final accessToken = encodeJwt(exp: futureExp);
    when(
      () => remote.login(email: 'rep1@tyrios.test', password: 'Pass@123'),
    ).thenAnswer(
      (_) async => {'accessToken': accessToken, 'refreshToken': 'refresh-1'},
    );

    final result = await repository.login(
      email: 'rep1@tyrios.test',
      password: 'Pass@123',
    );

    final session = result.fold(
      onFailure: (_) => null,
      onSuccess: (value) => value,
    );
    expect(session?.userId, 'rep-1');
    expect(session?.email, 'rep1@tyrios.test');
    expect(session?.role, 'rep');
    verify(
      () => tokenStore.saveTokens(
        accessToken: accessToken,
        refreshToken: 'refresh-1',
      ),
    ).called(1);
  });

  test('login maps 401 to AuthFailure', () async {
    when(
      () => remote.login(email: 'rep1@tyrios.test', password: 'wrong'),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/auth/token'),
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/auth/token'),
          statusCode: 401,
          data: {'message': 'Invalid credentials'},
        ),
        type: DioExceptionType.badResponse,
      ),
    );

    final result = await repository.login(
      email: 'rep1@tyrios.test',
      password: 'wrong',
    );

    final failure = result.fold(
      onFailure: (value) => value,
      onSuccess: (_) => null,
    );
    expect(failure, isA<AuthFailure>());
    expect(failure?.message, 'Invalid credentials');
    verifyNever(
      () => tokenStore.saveTokens(
        accessToken: any(named: 'accessToken'),
        refreshToken: any(named: 'refreshToken'),
      ),
    );
  });

  test('restoreSession returns null when no tokens are stored', () async {
    when(tokenStore.readAccessToken).thenAnswer((_) async => null);
    when(tokenStore.readRefreshToken).thenAnswer((_) async => null);

    final result = await repository.restoreSession();

    expect(
      result.fold(onFailure: (_) => 'failed', onSuccess: (value) => value),
      isNull,
    );
    verifyNever(() => remote.refresh(refreshToken: any(named: 'refreshToken')));
  });

  test('restoreSession reuses a still-valid access token', () async {
    final accessToken = encodeJwt(exp: futureExp);
    when(tokenStore.readAccessToken).thenAnswer((_) async => accessToken);
    when(tokenStore.readRefreshToken).thenAnswer((_) async => 'refresh-1');

    final result = await repository.restoreSession();

    final session = result.fold(
      onFailure: (_) => null,
      onSuccess: (value) => value,
    );
    expect(session, isA<AuthSession>());
    expect(session?.accessToken, accessToken);
    verifyNever(() => remote.refresh(refreshToken: any(named: 'refreshToken')));
  });

  test('restoreSession refreshes an expired access token', () async {
    final expiredToken = encodeJwt(exp: pastExp);
    final refreshedToken = encodeJwt(exp: futureExp);
    when(tokenStore.readAccessToken).thenAnswer((_) async => expiredToken);
    when(tokenStore.readRefreshToken).thenAnswer((_) async => 'refresh-1');
    when(() => remote.refresh(refreshToken: 'refresh-1')).thenAnswer(
      (_) async => {'accessToken': refreshedToken, 'refreshToken': 'refresh-2'},
    );

    final result = await repository.restoreSession();

    final session = result.fold(
      onFailure: (_) => null,
      onSuccess: (value) => value,
    );
    expect(session?.accessToken, refreshedToken);
    expect(session?.refreshToken, 'refresh-2');
    verify(
      () => tokenStore.saveTokens(
        accessToken: refreshedToken,
        refreshToken: 'refresh-2',
      ),
    ).called(1);
  });

  test('restoreSession clears local state when refresh is rejected', () async {
    final expiredToken = encodeJwt(exp: pastExp);
    when(tokenStore.readAccessToken).thenAnswer((_) async => expiredToken);
    when(tokenStore.readRefreshToken).thenAnswer((_) async => 'refresh-1');
    when(() => remote.refresh(refreshToken: 'refresh-1')).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/auth/refresh'),
        response: Response<dynamic>(
          requestOptions: RequestOptions(path: '/auth/refresh'),
          statusCode: 401,
          data: {'message': 'Invalid refresh token'},
        ),
        type: DioExceptionType.badResponse,
      ),
    );

    final result = await repository.restoreSession();

    expect(
      result.fold(onFailure: (_) => 'failed', onSuccess: (value) => value),
      isNull,
    );
    verify(tokenStore.clear).called(1);
    verify(hiveStorage.clear).called(1);
  });

  test('logout clears tokens and the Hive cache', () async {
    final result = await repository.logout();

    expect(result.isSuccess, isTrue);
    verify(tokenStore.clear).called(1);
    verify(hiveStorage.clear).called(1);
  });
}
