import 'dart:async';

import 'package:core_common/core_common.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/auth_session.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/restore_session_usecase.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required LoginUseCase loginUseCase,
    required LogoutUseCase logoutUseCase,
    required RestoreSessionUseCase restoreSessionUseCase,
    required SessionExpiryNotifier sessionExpiryNotifier,
  }) : _loginUseCase = loginUseCase,
       _logoutUseCase = logoutUseCase,
       _restoreSessionUseCase = restoreSessionUseCase,
       super(const AuthState.unknown()) {
    on<AuthStarted>(_onStarted);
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
  late final StreamSubscription<void> _expirySubscription;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    emit(const AuthState.restoring());
    final result = await _restoreSessionUseCase(const NoParams());
    result.fold(
      onFailure: (failure) => emit(AuthState.restoreFailure(failure.message)),
      onSuccess: (session) => emit(
        session == null
            ? const AuthState.unauthenticated()
            : AuthState.authenticated(session),
      ),
    );
  }

  Future<void> _onLoginSubmitted(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthState.loading());
    final result = await _loginUseCase(
      LoginParams(email: event.email, password: event.password),
    );
    result.fold(
      onFailure: (failure) => emit(AuthState.failure(failure.message)),
      onSuccess: (session) => emit(AuthState.authenticated(session)),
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
    return _logout(emit);
  }

  Future<void> _logout(Emitter<AuthState> emit) async {
    final session = state.session;
    final result = await _logoutUseCase(const NoParams());
    result.fold(
      onFailure: (failure) {
        if (session != null) {
          emit(AuthState.authenticated(session, message: failure.message));
          return;
        }
        emit(AuthState.failure(failure.message));
      },
      onSuccess: (_) => emit(const AuthState.unauthenticated()),
    );
  }

  @override
  Future<void> close() async {
    await _expirySubscription.cancel();
    return super.close();
  }
}
