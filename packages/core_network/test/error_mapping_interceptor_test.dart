import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:test/test.dart';

import 'helpers/scripted_adapter.dart';

void main() {
  test('maps HTTP 409 to ConflictException', () async {
    final dio = createDio(
      config: const AppConfig(
        flavor: AppFlavor.prod,
        baseUrl: 'https://api.tyrios.test',
        useMockApi: false,
      ),
    );
    dio.httpClientAdapter = ScriptedAdapter((options) async {
      return jsonResponse(409, {'message': 'Stale version'});
    });

    try {
      await dio.patch<Map<String, dynamic>>('/leads/lead-1');
      fail('expected a mapped DioException');
    } on DioException catch (error) {
      expect(error.error, isA<ConflictException>());
      expect(mapDioException(error), isA<ConflictFailure>());
      expect(mapDioException(error).message, 'Stale version');
    }
  });

  test('maps timeouts to TimeoutFailure', () {
    final failure = mapDioException(
      DioException(
        requestOptions: RequestOptions(path: '/leads'),
        type: DioExceptionType.receiveTimeout,
      ),
    );

    expect(failure, isA<TimeoutFailure>());
  });
}
