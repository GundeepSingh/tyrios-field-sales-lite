import 'dart:math';

import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:test/test.dart';

void main() {
  late Dio dio;

  setUp(() {
    dio = createDio(
      config: const AppConfig(
        flavor: AppFlavor.dev,
        baseUrl: 'https://mock.tyrios.local',
      ),
      mockApi: MockApi(random: Random(1), failureRate: 0),
      dioConfig: const DioConfig(retryDelay: Duration.zero),
    );
  });

  test('serves login and leads through Dio', () async {
    final login = await dio.post<Map<String, dynamic>>(
      '/auth/token',
      data: {'email': 'rep1@tyrios.test', 'password': 'Pass@123'},
    );

    final leads = await dio.get<Map<String, dynamic>>(
      '/leads',
      queryParameters: {'page': 1, 'q': 'Lead'},
      options: Options(
        headers: {'Authorization': 'Bearer ${login.data!['accessToken']}'},
      ),
    );

    expect(login.statusCode, 200);
    expect(leads.statusCode, 200);
    expect(leads.data!['total'], 15);
  });

  test('maps mock 401 responses to DioException', () async {
    expect(
      () => dio.get<Map<String, dynamic>>('/leads'),
      throwsA(
        isA<DioException>()
            .having((error) => error.response?.statusCode, 'statusCode', 401)
            .having(
              (error) => error.error,
              'error',
              isA<UnauthorizedException>(),
            ),
      ),
    );
  });
}
