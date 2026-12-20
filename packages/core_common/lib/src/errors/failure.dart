/// Typed failures the presentation layer can render.
sealed class Failure {
  const Failure(this.message);

  final String message;
}

final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Network unavailable']);
}

final class TimeoutFailure extends Failure {
  const TimeoutFailure([super.message = 'The request timed out']);
}

final class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Server error']);
}

final class AuthFailure extends Failure {
  const AuthFailure([super.message = 'Authentication failed']);
}

final class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Cache error']);
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

final class PermissionFailure extends Failure {
  const PermissionFailure([super.message = 'Not allowed']);
}

final class ConflictFailure extends Failure {
  const ConflictFailure([super.message = 'The lead was updated elsewhere']);
}
