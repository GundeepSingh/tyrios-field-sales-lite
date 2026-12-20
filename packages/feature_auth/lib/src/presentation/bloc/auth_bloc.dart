import 'dart:async';

import 'package:core_common/core_common.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/auth_session.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/restore_session_usecase.dart';
import 'login_form.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required LoginUseCase loginUseCase,
    required LogoutUseCase logoutUseCase,
    required RestoreSessionUseCase restoreSessionUseCase,
    required SessionExpiryNotifier sessionExpiryNotifier,
    LoginForm initialForm = const LoginForm(),
    AppLogger logger = const AppLogger(),
  }) : _loginUseCase = loginUseCase,
       _logoutUseCase = logoutUseCase,
       _restoreSessionUseCase = restoreSessionUseCase,
       _logger = logger,
       super(AuthState.unknown(form: initialForm)) {
    on<AuthStarted>(_onStarted);
    on<AuthEmailChanged>(_onEmailChanged);
    on<AuthPasswordChanged>(_onPasswordChanged);
    on<AuthLoginSubmitted>(_onLoginSubmitted);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthSessionExpired>(_onSessionExpired);
    _expirySubscription = sessionExpiryNotifier.onExpired.listen((_) {
      add(const AuthSessionExpired());
    });
  }

  final LoginUseCase _loginUseCase;
  final LogoutUseCase _logoutUseCase;
  final RestoreSessionUseCase _restoreSessionUseCase;
  final AppLogger _logger;
  late final StreamSubscription<void> _expirySubscription;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    emit(AuthState.restoring(form: state.form));
    final result = await _restoreSessionUseCase(const NoParams());
    result.fold(
      onFailure: (failure) {
        _logger.error(AppLogger.auth, 'session restore failed');
        emit(AuthState.restoreFailure(failure.message, form: state.form));
      },
      onSuccess: (session) {
        if (session == null) {
          _logger.info(AppLogger.auth, 'session restore found no session');
          emit(AuthState.unauthenticated(form: state.form));
          return;
        }
        _logger.info(
          AppLogger.auth,
          'session restored user=${session.userId} role=${session.role}',
        );
        emit(AuthState.authenticated(session, form: state.form));
      },
    );
  }

  void _onEmailChanged(AuthEmailChanged event, Emitter<AuthState> emit) {
    emit(
      state.copyWith(
        form: state.form.copyWith(email: event.email),
        clearEmailError: true,
        clearMessage: true,
      ),
    );
  }

  void _onPasswordChanged(AuthPasswordChanged event, Emitter<AuthState> emit) {
    emit(
      state.copyWith(
        form: state.form.copyWith(password: event.password),
        clearPasswordError: true,
        clearMessage: true,
      ),
    );
  }

  Future<void> _onLoginSubmitted(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    final email = state.form.email.trim();
    final password = state.form.password;
    final emailError = _validateEmail(email);
    final passwordError = _validatePassword(password);
    if (emailError != null || passwordError != null) {
      emit(
        AuthState.unauthenticated(
          form: state.form,
          emailError: emailError,
          passwordError: passwordError,
        ),
      );
      return;
    }

    emit(AuthState.loading(form: state.form));
    final result = await _loginUseCase(
      LoginParams(email: email, password: password),
    );
    result.fold(
      onFailure: (failure) {
        _logger.error(AppLogger.auth, 'login failed');
        emit(AuthState.failure(failure.message, form: state.form));
      },
      onSuccess: (session) {
        _logger.info(
          AppLogger.auth,
          'login succeeded user=${session.userId} role=${session.role}',
        );
        emit(AuthState.authenticated(session, form: state.form));
      },
    );
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) {
    return _logout(emit);
  }

  Future<void> _onSessionExpired(
    AuthSessionExpired event,
    Emitter<AuthState> emit,
  ) {
    _logger.error(AppLogger.auth, 'session expired, signing out');
    return _logout(emit);
  }

  Future<void> _logout(Emitter<AuthState> emit) async {
    final session = state.session;
    final form = state.form;
    _logger.info(AppLogger.auth, 'logout start');
    final result = await _logoutUseCase(const NoParams());
    result.fold(
      onFailure: (failure) {
        _logger.error(AppLogger.auth, 'logout failed');
        if (session != null) {
          emit(
            AuthState.authenticated(
              session,
              message: failure.message,
              form: form,
            ),
          );
          return;
        }
        emit(AuthState.failure(failure.message, form: form));
      },
      onSuccess: (_) {
        _logger.info(AppLogger.auth, 'logout succeeded, showing login');
        emit(AuthState.unauthenticated(form: form));
      },
    );
  }

  String? _validateEmail(String email) {
    if (email.isEmpty) {
      return 'Email is required';
    }
    if (!email.contains('@')) {
      return 'Enter a valid email';
    }
    return null;
  }

  String? _validatePassword(String password) {
    if (password.isEmpty) {
      return 'Password is required';
    }
    return null;
  }

  @override
  Future<void> close() async {
    await _expirySubscription.cancel();
    return super.close();
  }
}
