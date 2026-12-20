import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';
import 'login_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({
    required this.authenticatedHome,
    this.loginTitle = 'TYRIOS Field Sales',
    super.key,
  });

  final Widget authenticatedHome;
  final String loginTitle;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        return switch (state.status) {
          AuthStatus.unknown || AuthStatus.restoring => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          AuthStatus.authenticated => authenticatedHome,
          AuthStatus.restoreFailure => _RestoreFailureView(
            message: state.message ?? 'Unable to restore session',
          ),
          AuthStatus.loading ||
          AuthStatus.unauthenticated ||
          AuthStatus.failure => LoginPage(title: loginTitle),
        };
      },
    );
  }
}

class _RestoreFailureView extends StatelessWidget {
  const _RestoreFailureView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  context.read<AuthBloc>().add(const AuthStarted());
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
