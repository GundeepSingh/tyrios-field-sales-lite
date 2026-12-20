import 'dart:async';

import 'package:core_common/core_common.dart';
import 'package:core_sync/core_sync.dart';
import 'package:feature_auth/feature_auth.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tyrios_lite/authenticated_shell.dart';
import 'package:tyrios_lite/di/injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies(config: AppConfig.fromFlavor(appFlavor));
  runApp(const TyriosApp());
}

class TyriosApp extends StatefulWidget {
  const TyriosApp({super.key});

  @override
  State<TyriosApp> createState() => _TyriosAppState();
}

class _TyriosAppState extends State<TyriosApp> with WidgetsBindingObserver {
  late final AuthBloc _authBloc;
  late final SyncCoordinator _syncCoordinator;
  late final ConnectivityCubit _connectivityCubit;
  StreamSubscription<AuthState>? _authSubscription;
  bool _wasAuthenticated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _authBloc = sl<AuthBloc>()..add(const AuthStarted());
    _syncCoordinator = sl<SyncCoordinator>();
    _connectivityCubit = sl<ConnectivityCubit>();
    unawaited(_syncCoordinator.start());
    unawaited(_connectivityCubit.start());
    _authSubscription = _authBloc.stream.listen(_onAuthState);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncCoordinator.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_authSubscription?.cancel());
    unawaited(_authBloc.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = sl<AppConfig>();
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _authBloc),
        BlocProvider.value(value: _connectivityCubit),
      ],
      child: MaterialApp(
        title: config.appName,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F4C81)),
          useMaterial3: true,
        ),
        builder: (context, child) {
          return BlocBuilder<ConnectivityCubit, bool>(
            builder: (context, online) {
              final content = child ?? const SizedBox.shrink();
              if (online) {
                return content;
              }
              return Column(
                children: [
                  const SafeArea(bottom: false, child: OfflineBanner()),
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: content,
                    ),
                  ),
                ],
              );
            },
          );
        },
        home: AuthGate(
          authenticatedHome: const AuthenticatedShell(),
          loginTitle: config.loginTitle,
        ),
      ),
    );
  }

  void _onAuthState(AuthState state) {
    if (state.isAuthenticated && !_wasAuthenticated) {
      _syncCoordinator.onAuthenticated();
    }
    if (!state.isAuthenticated) {
      _syncCoordinator.onUnauthenticated();
    }
    _wasAuthenticated = state.isAuthenticated;
  }
}
