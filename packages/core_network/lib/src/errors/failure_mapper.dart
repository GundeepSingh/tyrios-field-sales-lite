import 'package:core_common/core_common.dart';
import 'package:dio/dio.dart';

import '../exceptions/api_exception.dart';

/// Maps transport errors to typed failures the UI can render.
Failure mapDioException(DioException error) {
  return mapApiException(ApiException.fromDio(error));
}

Failure mapApiException(ApiException error) {
  return switch (error) {
    NetworkException() => NetworkFailure(error.message),
    ApiTimeoutException() => TimeoutFailure(error.message),
    UnauthorizedException() => AuthFailure(error.message),
    ForbiddenException() => PermissionFailure(error.message),
    ConflictException() => ConflictFailure(error.message),
    ServerException() => ServerFailure(error.message),
    UnknownApiException() => ServerFailure(error.message),
  };
}
