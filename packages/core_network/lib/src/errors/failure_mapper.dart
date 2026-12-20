import 'package:core_common/core_common.dart';
import 'package:dio/dio.dart';

/// Maps transport errors to typed failures the UI can render.
Failure mapDioException(DioException error) {
  final statusCode = error.response?.statusCode;
  final message = _messageFrom(error.response?.data);

  if (statusCode == 401) {
    return AuthFailure(message ?? 'Invalid email or password');
  }
  if (statusCode == 403) {
    return PermissionFailure(message ?? 'Not allowed');
  }
  if (statusCode == 409) {
    return ConflictFailure(message ?? 'The lead was updated elsewhere');
  }
  if (statusCode != null && statusCode >= 500) {
    return ServerFailure(message ?? 'Server error. Try again.');
  }
  if (error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout) {
    return const NetworkFailure();
  }
  return ServerFailure(message ?? 'Unexpected server response');
}

String? _messageFrom(Object? data) {
  if (data is Map && data['message'] is String) {
    return data['message'] as String;
  }
  return null;
}
