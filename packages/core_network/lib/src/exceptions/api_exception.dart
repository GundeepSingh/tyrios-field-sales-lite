import 'package:dio/dio.dart';

/// Transport exceptions produced by the Dio layer.
/// Repositories map these to [Failure] models. UI never sees Dio types.
sealed class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.cause});

  factory ApiException.fromDio(DioException error) {
    final existing = error.error;
    if (existing is ApiException) {
      return existing;
    }

    final statusCode = error.response?.statusCode;
    final message = _messageFrom(error.response?.data);

    if (statusCode == 401) {
      return UnauthorizedException(message ?? 'Authentication failed');
    }
    if (statusCode == 403) {
      return ForbiddenException(message ?? 'Not allowed');
    }
    if (statusCode == 409) {
      return ConflictException(message ?? 'The lead was updated elsewhere');
    }
    if (statusCode != null && statusCode >= 500) {
      return ServerException(
        message ?? 'Server error. Try again.',
        statusCode: statusCode,
      );
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return ApiTimeoutException(cause: error);
    }
    if (error.type == DioExceptionType.connectionError) {
      return NetworkException(cause: error);
    }
    return UnknownApiException(
      message ?? 'Unexpected server response',
      statusCode: statusCode,
      cause: error,
    );
  }

  final String message;
  final int? statusCode;
  final Object? cause;

  @override
  String toString() => '$runtimeType($message)';
}

final class NetworkException extends ApiException {
  const NetworkException({super.cause, String message = 'Network unavailable'})
    : super(message);
}

final class ApiTimeoutException extends ApiException {
  const ApiTimeoutException({
    super.cause,
    String message = 'The request timed out',
  }) : super(message);
}

final class UnauthorizedException extends ApiException {
  const UnauthorizedException([super.message = 'Authentication failed'])
    : super(statusCode: 401);
}

final class ForbiddenException extends ApiException {
  const ForbiddenException([super.message = 'Not allowed'])
    : super(statusCode: 403);
}

final class ConflictException extends ApiException {
  const ConflictException([super.message = 'The lead was updated elsewhere'])
    : super(statusCode: 409);
}

final class ServerException extends ApiException {
  const ServerException(super.message, {super.statusCode, super.cause});
}

final class UnknownApiException extends ApiException {
  const UnknownApiException(super.message, {super.statusCode, super.cause});
}

String? _messageFrom(Object? data) {
  if (data is Map && data['message'] is String) {
    return data['message'] as String;
  }
  return null;
}
