import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';
import '../widgets/auth_text_field.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({this.title = 'TYRIOS Field Sales', super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  final isLoading = state.status == AuthStatus.loading;
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Sign in to continue',
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),
                      AuthTextField(
                        key: const ValueKey('login-email'),
                        initialValue: state.form.email,
                        label: 'Email',
                        errorText: state.emailError,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        onChanged: (value) {
                          context.read<AuthBloc>().add(AuthEmailChanged(value));
                        },
                      ),
                      const SizedBox(height: 16),
                      AuthTextField(
                        key: const ValueKey('login-password'),
                        initialValue: state.form.password,
                        label: 'Password',
                        errorText: state.passwordError,
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        onChanged: (value) {
                          context.read<AuthBloc>().add(
                            AuthPasswordChanged(value),
                          );
                        },
                        onSubmitted: (_) {
                          context.read<AuthBloc>().add(
                            const AuthLoginSubmitted(),
                          );
                        },
                      ),
                      if (state.status == AuthStatus.failure &&
                          state.message != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          state.message!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: isLoading
                            ? null
                            : () {
                                context.read<AuthBloc>().add(
                                  const AuthLoginSubmitted(),
                                );
                              },
                        child: isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Sign in'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
