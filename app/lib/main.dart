import 'dart:async';

import 'package:core_sync/core_sync.dart';
import 'package:feature_auth/feature_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tyrios_lite/authenticated_shell.dart';
import 'package:tyrios_lite/di/injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  runApp(const TyriosApp());
}

class TyriosApp extends StatefulWidget {
  const TyriosApp({super.key});

  @override
  State<TyriosApp> createState() => _TyriosAppState();
}

class _TyriosAppState extends State<TyriosApp> {
  late final AuthBloc _authBloc;
  late final SyncCoordinator _syncCoordinator;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authBloc = sl<AuthBloc>()..add(const AuthStarted());
    _syncCoordinator = sl<SyncCoordinator>()..start();
    _authSubscription = _authBloc.stream.listen((state) {
      if (state.isAuthenticated) {
        _syncCoordinator.onAuthenticated();
      }
    });
  }

  @override
  void dispose() {
    unawaited(_authSubscription?.cancel());
    unawaited(_authBloc.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _authBloc,
      child: MaterialApp(
        title: 'TYRIOS Field Sales Lite',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F4C81)),
          useMaterial3: true,
        ),
        home: const AuthGate(authenticatedHome: AuthenticatedShell()),
      ),
    );
  }
}
