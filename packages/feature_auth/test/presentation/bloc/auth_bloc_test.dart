import 'package:bloc_test/bloc_test.dart';
import 'package:core_common/core_common.dart';
import 'package:feature_auth/src/domain/entities/auth_session.dart';
import 'package:feature_auth/src/domain/usecases/login_usecase.dart';
import 'package:feature_auth/src/domain/usecases/logout_usecase.dart';
import 'package:feature_auth/src/domain/usecases/restore_session_usecase.dart';
import 'package:feature_auth/src/presentation/bloc/auth_bloc.dart';
import 'package:feature_auth/src/presentation/bloc/login_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLoginUseCase extends Mock implements LoginUseCase {}

class MockLogoutUseCase extends Mock implements LogoutUseCase {}

class MockRestoreSessionUseCase extends Mock implements RestoreSessionUseCase {}

void main() {
  late MockLoginUseCase loginUseCase;
  late MockLogoutUseCase logoutUseCase;
  late MockRestoreSessionUseCase restoreSessionUseCase;
  late SessionExpiryNotifier sessionExpiryNotifier;

  const session = AuthSession(
    userId: 'rep-1',
    email: 'rep1@tyrios.test',
    role: 'rep',
    accessToken: 'access',
    refreshToken: 'refresh',
  );

  setUpAll(() {
    registerFallbackValue(const LoginParams(email: '', password: ''));
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    loginUseCase = MockLoginUseCase();
    logoutUseCase = MockLogoutUseCase();
    restoreSessionUseCase = MockRestoreSessionUseCase();
    sessionExpiryNotifier = SessionExpiryNotifier();
  });

  tearDown(() async {
    await sessionExpiryNotifier.dispose();
  });

  AuthBloc buildBloc() {
    return AuthBloc(
      loginUseCase: loginUseCase,
      logoutUseCase: logoutUseCase,
      restoreSessionUseCase: restoreSessionUseCase,
      sessionExpiryNotifier: sessionExpiryNotifier,
    );
  }

  blocTest<AuthBloc, AuthState>(
    'restores an existing session on start',
    build: () {
      when(
        () => restoreSessionUseCase(any()),
      ).thenAnswer((_) async => const Success(session));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => [
      const AuthState.restoring(),
      const AuthState.authenticated(session),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'emits unauthenticated when no session is stored',
    build: () {
      when(
        () => restoreSessionUseCase(any()),
      ).thenAnswer((_) async => const Success(null));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => [
      const AuthState.restoring(),
      const AuthState.unauthenticated(),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'emits restoreFailure when session restore fails',
    build: () {
      when(
        () => restoreSessionUseCase(any()),
      ).thenAnswer((_) async => const FailureResult(NetworkFailure()));
      return buildBloc();
    },
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => [
      const AuthState.restoring(),
      const AuthState.restoreFailure('Network unavailable'),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'updates the login form entity when fields change',
    build: buildBloc,
    act: (bloc) {
      bloc
        ..add(const AuthEmailChanged('rep1@tyrios.test'))
        ..add(const AuthPasswordChanged('Pass@123'));
    },
    expect: () => [
      const AuthState.unknown(form: LoginForm(email: 'rep1@tyrios.test')),
      const AuthState.unknown(
        form: LoginForm(email: 'rep1@tyrios.test', password: 'Pass@123'),
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'keeps login validation in the bloc',
    build: buildBloc,
    act: (bloc) => bloc.add(const AuthLoginSubmitted()),
    expect: () => [
      const AuthState.unauthenticated(
        emailError: 'Email is required',
        passwordError: 'Password is required',
      ),
    ],
    verify: (_) {
      verifyNever(() => loginUseCase(any()));
    },
  );

  blocTest<AuthBloc, AuthState>(
    'emits authenticated after a successful login',
    build: () {
      when(
        () => loginUseCase(any()),
      ).thenAnswer((_) async => const Success(session));
      return buildBloc();
    },
    seed: () => const AuthState.unauthenticated(
      form: LoginForm(email: 'rep1@tyrios.test', password: 'Pass@123'),
    ),
    act: (bloc) => bloc.add(const AuthLoginSubmitted()),
    expect: () => [
      const AuthState.loading(
        form: LoginForm(email: 'rep1@tyrios.test', password: 'Pass@123'),
      ),
      const AuthState.authenticated(
        session,
        form: LoginForm(email: 'rep1@tyrios.test', password: 'Pass@123'),
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'emits failure when login is rejected',
    build: () {
      when(() => loginUseCase(any())).thenAnswer(
        (_) async => const FailureResult(AuthFailure('Invalid credentials')),
      );
      return buildBloc();
    },
    seed: () => const AuthState.unauthenticated(
      form: LoginForm(email: 'rep1@tyrios.test', password: 'wrong'),
    ),
    act: (bloc) => bloc.add(const AuthLoginSubmitted()),
    expect: () => [
      const AuthState.loading(
        form: LoginForm(email: 'rep1@tyrios.test', password: 'wrong'),
      ),
      const AuthState.failure(
        'Invalid credentials',
        form: LoginForm(email: 'rep1@tyrios.test', password: 'wrong'),
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'emits unauthenticated after logout',
    build: () {
      when(
        () => logoutUseCase(any()),
      ).thenAnswer((_) async => const Success(null));
      return buildBloc();
    },
    seed: () => const AuthState.authenticated(session),
    act: (bloc) => bloc.add(const AuthLogoutRequested()),
    expect: () => [const AuthState.unauthenticated()],
  );

  blocTest<AuthBloc, AuthState>(
    'logs out when refresh fails and the session expires',
    build: () {
      when(
        () => logoutUseCase(any()),
      ).thenAnswer((_) async => const Success(null));
      return buildBloc();
    },
    seed: () => const AuthState.authenticated(session),
    act: (bloc) => sessionExpiryNotifier.notifyExpired(),
    expect: () => [const AuthState.unauthenticated()],
  );
}
