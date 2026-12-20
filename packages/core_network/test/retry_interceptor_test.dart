import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:test/test.dart';

import 'helpers/scripted_adapter.dart';

Dio buildDio(ScriptedAdapter adapter) {
  final dio = createDio(
    config: const AppConfig(
      flavor: AppFlavor.prod,
      baseUrl: 'https://api.tyrios.test',
      useMockApi: false,
    ),
    dioConfig: const DioConfig(retryDelay: Duration.zero),
  );
  dio.httpClientAdapter = adapter;
  return dio;
}

void main() {
  test('retries a GET after a transient 500', () async {
    final adapter = ScriptedAdapter((options) async {
      if (options.extra[RetryInterceptor.retryCountKey] == null) {
        return jsonResponse(500, {'message': 'Temporary failure'});
      }
      return jsonResponse(200, {'ok': true});
    });
    final dio = buildDio(adapter);

    final response = await dio.get<Map<String, dynamic>>('/leads');

    expect(response.statusCode, 200);
    expect(adapter.calls, 2);
  });

  test('does not retry HTTP 401', () async {
    final adapter = ScriptedAdapter((options) async {
      return jsonResponse(401, {'message': 'Unauthorized'});
    });
    final dio = buildDio(adapter);

    await expectLater(
      dio.get<Map<String, dynamic>>('/leads'),
      throwsA(
        isA<DioException>().having(
          (error) => error.error,
          'error',
          isA<UnauthorizedException>(),
        ),
      ),
    );
    expect(adapter.calls, 1);
  });

  test('does not retry a lead create POST', () async {
    final adapter = ScriptedAdapter((options) async {
      return jsonResponse(500, {'message': 'Temporary failure'});
    });
    final dio = buildDio(adapter);

    await expectLater(
      dio.post<Map<String, dynamic>>('/leads', data: {'name': 'Ada'}),
      throwsA(isA<DioException>()),
    );
    expect(adapter.calls, 1);
  });
}
