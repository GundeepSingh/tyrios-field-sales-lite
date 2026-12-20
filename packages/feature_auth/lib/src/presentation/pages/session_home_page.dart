import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/auth_bloc.dart';

/// Temporary authenticated shell until the leads feature UI lands.
class SessionHomePage extends StatelessWidget {
  const SessionHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          current.isAuthenticated &&
          current.message != null &&
          current.message != previous.message,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.message!)));
      },
      builder: (context, state) {
        final session = state.session;
        return Scaffold(
          appBar: AppBar(
            title: const Text('TYRIOS Field Sales Lite'),
            actions: [
              IconButton(
                tooltip: 'Log out',
                onPressed: () {
                  context.read<AuthBloc>().add(const AuthLogoutRequested());
                },
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(session?.email ?? ''),
                const SizedBox(height: 8),
                Text(
                  session?.isManager ?? false ? 'Sales Manager' : 'Sales Rep',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
