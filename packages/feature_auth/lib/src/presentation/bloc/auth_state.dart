part of 'auth_bloc.dart';

enum AuthStatus {
  unknown,
  restoring,
  loading,
  authenticated,
  unauthenticated,
  failure,
  restoreFailure,
}

class AuthState extends Equatable {
  const AuthState._({required this.status, this.session, this.message});

  const AuthState.unknown() : this._(status: AuthStatus.unknown);

  const AuthState.restoring() : this._(status: AuthStatus.restoring);

  const AuthState.loading() : this._(status: AuthStatus.loading);

  const AuthState.authenticated(AuthSession session, {String? message})
    : this._(
        status: AuthStatus.authenticated,
        session: session,
        message: message,
      );

  const AuthState.unauthenticated()
    : this._(status: AuthStatus.unauthenticated);

  const AuthState.failure(String message)
    : this._(status: AuthStatus.failure, message: message);

  const AuthState.restoreFailure(String message)
    : this._(status: AuthStatus.restoreFailure, message: message);

  final AuthStatus status;
  final AuthSession? session;
  final String? message;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  @override
  List<Object?> get props => [status, session, message];
}
