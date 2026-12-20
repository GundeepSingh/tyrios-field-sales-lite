import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:test/test.dart';

import 'helpers/memory_token_store.dart';

void main() {
  test('applies connect, send, and receive timeouts', () {
    final dio = createDio(
      config: const AppConfig(
        flavor: AppFlavor.dev,
        baseUrl: 'https://mock.tyrios.local',
      ),
      dioConfig: const DioConfig(
        connectTimeout: Duration(seconds: 4),
        sendTimeout: Duration(seconds: 5),
        receiveTimeout: Duration(seconds: 6),
      ),
    );

    expect(dio.options.connectTimeout, const Duration(seconds: 4));
    expect(dio.options.sendTimeout, const Duration(seconds: 5));
    expect(dio.options.receiveTimeout, const Duration(seconds: 6));
  });

  test('registers logging, mapping, retry, auth, and mock interceptors', () {
    final dio = createDio(
      config: const AppConfig(
        flavor: AppFlavor.dev,
        baseUrl: 'https://mock.tyrios.local',
      ),
      mockApi: MockApi(failureRate: 0),
      tokenStore: MemoryTokenStore(),
    );

    expect(dio.interceptors.whereType<LoggingInterceptor>(), hasLength(1));
    expect(dio.interceptors.whereType<ErrorMappingInterceptor>(), hasLength(1));
    expect(dio.interceptors.whereType<RetryInterceptor>(), hasLength(1));
    expect(dio.interceptors.whereType<AuthInterceptor>(), hasLength(1));
    expect(dio.interceptors.whereType<MockApiInterceptor>(), hasLength(1));
  });
}
