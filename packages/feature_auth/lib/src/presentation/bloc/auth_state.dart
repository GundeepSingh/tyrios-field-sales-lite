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
  const AuthState._({
    required this.status,
    this.session,
    this.message,
    this.form = const LoginForm(),
    this.emailError,
    this.passwordError,
  });

  const AuthState.unknown({LoginForm form = const LoginForm()})
    : this._(status: AuthStatus.unknown, form: form);

  const AuthState.restoring({LoginForm form = const LoginForm()})
    : this._(status: AuthStatus.restoring, form: form);

  const AuthState.loading({LoginForm form = const LoginForm()})
    : this._(status: AuthStatus.loading, form: form);

  const AuthState.authenticated(
    AuthSession session, {
    String? message,
    LoginForm form = const LoginForm(),
  }) : this._(
         status: AuthStatus.authenticated,
         session: session,
         message: message,
         form: form,
       );

  const AuthState.unauthenticated({
    LoginForm form = const LoginForm(),
    String? emailError,
    String? passwordError,
  }) : this._(
         status: AuthStatus.unauthenticated,
         form: form,
         emailError: emailError,
         passwordError: passwordError,
       );

  const AuthState.failure(String message, {LoginForm form = const LoginForm()})
    : this._(status: AuthStatus.failure, message: message, form: form);

  const AuthState.restoreFailure(
    String message, {
    LoginForm form = const LoginForm(),
  }) : this._(status: AuthStatus.restoreFailure, message: message, form: form);

  final AuthStatus status;
  final AuthSession? session;
  final String? message;
  final LoginForm form;
  final String? emailError;
  final String? passwordError;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    AuthSession? session,
    String? message,
    LoginForm? form,
    String? emailError,
    String? passwordError,
    bool clearMessage = false,
    bool clearEmailError = false,
    bool clearPasswordError = false,
  }) {
    return AuthState._(
      status: status ?? this.status,
      session: session ?? this.session,
      message: clearMessage ? null : message ?? this.message,
      form: form ?? this.form,
      emailError: clearEmailError ? null : emailError ?? this.emailError,
      passwordError: clearPasswordError
          ? null
          : passwordError ?? this.passwordError,
    );
  }

  @override
  List<Object?> get props => [
    status,
    session,
    message,
    form,
    emailError,
    passwordError,
  ];
}
