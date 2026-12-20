import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:dio/dio.dart';
import 'package:test/test.dart';

DioException dioError({required int statusCode, Map<String, dynamic>? body}) {
  final options = RequestOptions(path: '/auth/token');
  return DioException(
    requestOptions: options,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: statusCode,
      data: body,
    ),
    type: DioExceptionType.badResponse,
  );
}

void main() {
  test('maps 401 to AuthFailure using the API message', () {
    final failure = mapDioException(
      dioError(statusCode: 401, body: {'message': 'Invalid credentials'}),
    );

    expect(failure, isA<AuthFailure>());
    expect(failure.message, 'Invalid credentials');
  });

  test('maps 500 to ServerFailure', () {
    final failure = mapDioException(
      dioError(statusCode: 500, body: {'message': 'Temporary failure'}),
    );

    expect(failure, isA<ServerFailure>());
    expect(failure.message, 'Temporary failure');
  });

  test('maps connection errors to NetworkFailure', () {
    final failure = mapDioException(
      DioException(
        requestOptions: RequestOptions(path: '/auth/token'),
        type: DioExceptionType.connectionError,
      ),
    );

    expect(failure, isA<NetworkFailure>());
  });

  test('maps ApiException instances already attached to DioException', () {
    final failure = mapDioException(
      DioException(
        requestOptions: RequestOptions(path: '/leads'),
        error: const ForbiddenException(
          'Only managers are allowed to set status won/lost. Please login as a manager',
        ),
      ),
    );

    expect(failure, isA<PermissionFailure>());
  });
}
