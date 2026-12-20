import 'package:bloc_test/bloc_test.dart';
import 'package:feature_auth/src/presentation/bloc/auth_bloc.dart';
import 'package:feature_auth/src/presentation/bloc/login_form.dart';
import 'package:feature_auth/src/presentation/pages/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  late MockAuthBloc authBloc;

  setUpAll(() {
    registerFallbackValue(const AuthLoginSubmitted());
    registerFallbackValue(const AuthEmailChanged(''));
    registerFallbackValue(const AuthPasswordChanged(''));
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
          child: const LoginPage(title: 'TYRIOS Dev Portal'),
        ),
      ),
    );
  }

  testWidgets('shows the flavor login title', (tester) async {
    await pumpLogin(tester);

    expect(find.text('TYRIOS Dev Portal'), findsOneWidget);
    expect(find.text('TYRIOS Field Sales Lite'), findsNothing);
  });

  testWidgets('prefills email and password from the bloc form entity', (
    tester,
  ) async {
    when(() => authBloc.state).thenReturn(
      const AuthState.unauthenticated(
        form: LoginForm(email: 'rep1@tyrios.test', password: 'Pass@123'),
      ),
    );

    await pumpLogin(tester);

    expect(find.text('rep1@tyrios.test'), findsOneWidget);
    final passwordField = tester.widget<EditableText>(
      find.byType(EditableText).at(1),
    );
    expect(passwordField.controller.text, 'Pass@123');
  });

  testWidgets('shows validation errors from the bloc', (tester) async {
    when(() => authBloc.state).thenReturn(
      const AuthState.unauthenticated(
        emailError: 'Email is required',
        passwordError: 'Password is required',
      ),
    );

    await pumpLogin(tester);

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('sends field updates and submit through the bloc', (
    tester,
  ) async {
    await pumpLogin(tester);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'rep1@tyrios.test',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Pass@123');
    await tester.tap(find.text('Sign in'));
    await tester.pump();

    verify(
      () => authBloc.add(const AuthEmailChanged('rep1@tyrios.test')),
    ).called(1);
    verify(() => authBloc.add(const AuthPasswordChanged('Pass@123'))).called(1);
    verify(() => authBloc.add(const AuthLoginSubmitted())).called(1);
  });

  testWidgets('renders the login failure message', (tester) async {
    when(
      () => authBloc.state,
    ).thenReturn(const AuthState.failure('Invalid credentials'));

    await pumpLogin(tester);

    expect(find.text('Invalid credentials'), findsOneWidget);
  });
}
