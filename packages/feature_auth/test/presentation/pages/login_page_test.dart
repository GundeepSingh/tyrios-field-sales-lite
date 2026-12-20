import 'package:bloc_test/bloc_test.dart';
import 'package:feature_auth/src/presentation/bloc/auth_bloc.dart';
import 'package:feature_auth/src/presentation/pages/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  late MockAuthBloc authBloc;

  setUpAll(() {
    registerFallbackValue(const AuthLoginSubmitted(email: '', password: ''));
  });

  setUp(() {
    authBloc = MockAuthBloc();
    when(() => authBloc.state).thenReturn(const AuthState.unauthenticated());
  });

  Future<void> pumpLogin(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: const LoginPage(),
        ),
      ),
    );
  }

  testWidgets('shows validation errors for empty credentials', (tester) async {
    await pumpLogin(tester);

    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
    verifyNever(() => authBloc.add(any()));
  });

  testWidgets('submits trimmed credentials through the bloc', (tester) async {
    await pumpLogin(tester);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'rep1@tyrios.test',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Pass@123');
    await tester.tap(find.text('Sign in'));
    await tester.pump();

    verify(
      () => authBloc.add(
        const AuthLoginSubmitted(
          email: 'rep1@tyrios.test',
          password: 'Pass@123',
        ),
      ),
    ).called(1);
  });

  testWidgets('renders the login failure message', (tester) async {
    when(
      () => authBloc.state,
    ).thenReturn(const AuthState.failure('Invalid credentials'));

    await pumpLogin(tester);

    expect(find.text('Invalid credentials'), findsOneWidget);
  });
}
