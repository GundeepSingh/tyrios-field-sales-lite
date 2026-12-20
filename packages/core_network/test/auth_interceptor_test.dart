import 'dart:math';

import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:test/test.dart';

import 'helpers/memory_token_store.dart';

class _RefreshCounter extends Interceptor {
  int refreshCalls = 0;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.uri.path.endsWith('/auth/refresh')) {
      refreshCalls += 1;
    }
    handler.next(options);
  }
}

void main() {
  late MemoryTokenStore tokenStore;
  late SessionExpiryNotifier sessionExpiryNotifier;
  late Dio dio;

  setUp(() {
    tokenStore = MemoryTokenStore();
    sessionExpiryNotifier = SessionExpiryNotifier();
    dio = createDio(
      config: const AppConfig(
        flavor: AppFlavor.dev,
        baseUrl: 'https://mock.tyrios.local',
      ),
      mockApi: MockApi(random: Random(1), failureRate: 0),
      tokenStore: tokenStore,
      sessionExpiryNotifier: sessionExpiryNotifier,
      dioConfig: const DioConfig(retryDelay: Duration.zero),
    );
  });

  tearDown(() async {
    await sessionExpiryNotifier.dispose();
  });

  test('attaches the stored access token to protected requests', () async {
    final login = await dio.post<Map<String, dynamic>>(
      '/auth/token',
      data: {'email': 'rep1@tyrios.test', 'password': 'Pass@123'},
    );
    await tokenStore.saveTokens(
      accessToken: login.data!['accessToken'] as String,
      refreshToken: login.data!['refreshToken'] as String,
    );

    final leads = await dio.get<Map<String, dynamic>>('/leads');

    expect(leads.statusCode, 200);
    expect(leads.data!['items'], isA<List<dynamic>>());
  });

  test('does not attach a bearer token to login', () async {
    await tokenStore.saveTokens(
      accessToken: 'stale-access',
      refreshToken: 'stale-refresh',
    );

    final login = await dio.post<Map<String, dynamic>>(
      '/auth/token',
      data: {'email': 'rep1@tyrios.test', 'password': 'Pass@123'},
    );

    expect(login.statusCode, 200);
  });

  test('refreshes an expired access token and retries the request', () async {
    var now = DateTime.utc(2026, 1, 1, 12);
    dio = createDio(
      config: const AppConfig(
        flavor: AppFlavor.dev,
        baseUrl: 'https://mock.tyrios.local',
      ),
      mockApi: MockApi(random: Random(1), failureRate: 0, clock: () => now),
      tokenStore: tokenStore,
      sessionExpiryNotifier: sessionExpiryNotifier,
      dioConfig: const DioConfig(retryDelay: Duration.zero),
    );

    final login = await dio.post<Map<String, dynamic>>(
      '/auth/token',
      data: {'email': 'rep1@tyrios.test', 'password': 'Pass@123'},
    );
    await tokenStore.saveTokens(
      accessToken: login.data!['accessToken'] as String,
      refreshToken: login.data!['refreshToken'] as String,
    );

    now = now.add(const Duration(minutes: 2));
    final leads = await dio.get<Map<String, dynamic>>('/leads');

    expect(leads.statusCode, 200);
    expect(tokenStore.accessToken, isNot(login.data!['accessToken']));
  });

  test('queues concurrent 401s behind a single refresh request', () async {
    var now = DateTime.utc(2026, 1, 1, 12);
    final mockApi = MockApi(
      random: Random(1),
      failureRate: 0,
      clock: () => now,
    );
    final counter = _RefreshCounter();
    dio = createDio(
      config: const AppConfig(
        flavor: AppFlavor.dev,
        baseUrl: 'https://mock.tyrios.local',
      ),
      mockApi: mockApi,
      tokenStore: tokenStore,
      sessionExpiryNotifier: sessionExpiryNotifier,
      dioConfig: const DioConfig(retryDelay: Duration.zero),
    );
    dio.interceptors.insert(dio.interceptors.length - 1, counter);

    final login = await dio.post<Map<String, dynamic>>(
      '/auth/token',
      data: {'email': 'rep1@tyrios.test', 'password': 'Pass@123'},
    );
    await tokenStore.saveTokens(
      accessToken: login.data!['accessToken'] as String,
      refreshToken: login.data!['refreshToken'] as String,
    );
    final originalRefresh = tokenStore.refreshToken;

    now = now.add(const Duration(minutes: 2));
    final responses = await Future.wait([
      dio.get<Map<String, dynamic>>('/leads'),
      dio.get<Map<String, dynamic>>('/leads', queryParameters: {'page': 1}),
      dio.get<Map<String, dynamic>>('/leads', queryParameters: {'q': 'Lead'}),
    ]);

    expect(responses.every((response) => response.statusCode == 200), isTrue);
    expect(counter.refreshCalls, 1);
    expect(tokenStore.refreshToken, isNot(originalRefresh));
    expect(mockApi.store.refreshTokens.containsKey(originalRefresh), isFalse);
    expect(mockApi.store.refreshTokens, hasLength(1));
  });

  test('logs out when the refresh token expires', () async {
    var now = DateTime.utc(2026, 1, 1, 12);
    dio = createDio(
      config: const AppConfig(
        flavor: AppFlavor.dev,
        baseUrl: 'https://mock.tyrios.local',
      ),
      mockApi: MockApi(random: Random(1), failureRate: 0, clock: () => now),
      tokenStore: tokenStore,
      sessionExpiryNotifier: sessionExpiryNotifier,
      dioConfig: const DioConfig(retryDelay: Duration.zero),
    );

    final login = await dio.post<Map<String, dynamic>>(
      '/auth/token',
      data: {'email': 'rep1@tyrios.test', 'password': 'Pass@123'},
    );
    await tokenStore.saveTokens(
      accessToken: login.data!['accessToken'] as String,
      refreshToken: login.data!['refreshToken'] as String,
    );

    final expired = expectLater(sessionExpiryNotifier.onExpired, emits(null));
    now = now.add(const Duration(minutes: 3));

    await expectLater(
      dio.get<Map<String, dynamic>>('/leads'),
      throwsA(isA<DioException>()),
    );
    await expired;
    expect(tokenStore.accessToken, isNull);
    expect(tokenStore.refreshToken, isNull);
  });

  test('logs out when refresh fails', () async {
    var now = DateTime.utc(2026, 1, 1, 12);
    dio = createDio(
      config: const AppConfig(
        flavor: AppFlavor.dev,
        baseUrl: 'https://mock.tyrios.local',
      ),
      mockApi: MockApi(random: Random(1), failureRate: 0, clock: () => now),
      tokenStore: tokenStore,
      sessionExpiryNotifier: sessionExpiryNotifier,
      dioConfig: const DioConfig(retryDelay: Duration.zero),
    );

    final login = await dio.post<Map<String, dynamic>>(
      '/auth/token',
      data: {'email': 'rep1@tyrios.test', 'password': 'Pass@123'},
    );
    await tokenStore.saveTokens(
      accessToken: login.data!['accessToken'] as String,
      refreshToken: 'invalid-refresh-token',
    );

    final expired = expectLater(sessionExpiryNotifier.onExpired, emits(null));
    now = now.add(const Duration(minutes: 2));

    await expectLater(
      dio.get<Map<String, dynamic>>('/leads'),
      throwsA(isA<DioException>()),
    );
    await expired;
    expect(tokenStore.accessToken, isNull);
    expect(tokenStore.refreshToken, isNull);
    expect(login.data!['accessToken'], isNotEmpty);
  });
}
