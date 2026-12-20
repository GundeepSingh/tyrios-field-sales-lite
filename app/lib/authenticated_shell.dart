import 'package:feature_auth/feature_auth.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tyrios_lite/di/injection.dart';

/// Composition-root shell. Feature packages never import each other.
class AuthenticatedShell extends StatelessWidget {
  const AuthenticatedShell({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          current.isAuthenticated &&
          current.message != null &&
          current.message != previous.message,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.message!)));
      },
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final session = state.session;
          if (session == null) {
            return const SizedBox.shrink();
          }
          return BlocProvider(
            create: (_) => sl<LeadListBloc>()..add(const LeadListStarted()),
            child: LeadListPage(
              actor: LeadActor(
                userId: session.userId,
                isManager: session.isManager,
              ),
              onLogout: () {
                context.read<AuthBloc>().add(const AuthLogoutRequested());
              },
            ),
          );
        },
      ),
    );
  }
}
