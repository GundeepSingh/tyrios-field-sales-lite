import 'package:bloc_test/bloc_test.dart';
import 'package:feature_auth/src/domain/entities/auth_session.dart';
import 'package:feature_auth/src/presentation/bloc/auth_bloc.dart';
import 'package:feature_auth/src/presentation/pages/auth_gate.dart';
import 'package:feature_auth/src/presentation/pages/session_home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  late MockAuthBloc authBloc;

  const session = AuthSession(
    userId: 'rep-1',
    email: 'rep1@tyrios.test',
    role: 'rep',
    accessToken: 'access',
    refreshToken: 'refresh',
  );

  setUp(() {
    authBloc = MockAuthBloc();
  });

  Future<void> pumpGate(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: const AuthGate(authenticatedHome: SessionHomePage()),
        ),
      ),
    );
  }

  testWidgets('shows the login page when unauthenticated', (tester) async {
    when(() => authBloc.state).thenReturn(const AuthState.unauthenticated());

    await pumpGate(tester);

    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('shows the session shell when authenticated', (tester) async {
    when(
      () => authBloc.state,
    ).thenReturn(const AuthState.authenticated(session));

    await pumpGate(tester);

    expect(find.text('rep1@tyrios.test'), findsOneWidget);
    expect(find.text('Sales Rep'), findsOneWidget);
    expect(find.byTooltip('Log out'), findsOneWidget);
  });

  testWidgets('retries session restore after a restore failure', (
    tester,
  ) async {
    when(
      () => authBloc.state,
    ).thenReturn(const AuthState.restoreFailure('Network unavailable'));

    await pumpGate(tester);
    await tester.tap(find.text('Retry'));

    verify(() => authBloc.add(const AuthStarted())).called(1);
  });
}
