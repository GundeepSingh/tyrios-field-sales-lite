import 'dart:async';

import 'package:core_common/core_common.dart';

import '../connectivity/connectivity_monitor.dart';
import 'sync_service.dart';

/// Owns automatic sync across auth, connectivity, and app lifecycle.
/// Sync always runs in the background and never gates the UI.
class SyncCoordinator {
  SyncCoordinator({
    required SyncService syncService,
    required ConnectivityMonitor connectivityMonitor,
    this.backgroundInterval = const Duration(minutes: 5),
    AppLogger logger = const AppLogger(),
  }) : _syncService = syncService,
       _connectivityMonitor = connectivityMonitor,
       _logger = logger;

  final SyncService _syncService;
  final ConnectivityMonitor _connectivityMonitor;
  final Duration backgroundInterval;
  final AppLogger _logger;
  StreamSubscription<bool>? _connectivitySubscription;
  Timer? _backgroundTimer;
  bool _wasOnline = true;
  bool _authenticated = false;
  bool _started = false;

  Future<void> start() async {
    if (_started) {
      return;
    }
    _started = true;
    _wasOnline = await _connectivityMonitor.isOnline;
    _logger.info(AppLogger.sync, 'coordinator start online=$_wasOnline');
    _connectivitySubscription = _connectivityMonitor.onStatusChanged.listen((
      online,
    ) {
      final reconnected = online && !_wasOnline;
      _wasOnline = online;
      _logger.info(
        AppLogger.sync,
        'connectivity online=$online reconnected=$reconnected',
      );
      if (reconnected) {
        _syncIfAuthenticated('reconnect');
      }
    });
  }

  void onAuthenticated() {
    _authenticated = true;
    _logger.info(AppLogger.sync, 'coordinator authenticated');
    _startBackgroundSync();
    _syncIfAuthenticated('authenticated');
  }

  void onUnauthenticated() {
    _authenticated = false;
    _backgroundTimer?.cancel();
    _backgroundTimer = null;
    _syncService.cancelRetry();
    _logger.info(AppLogger.sync, 'coordinator unauthenticated');
  }

  void onAppResumed() {
    _syncIfAuthenticated('resume');
  }

  Future<void> dispose() async {
    _backgroundTimer?.cancel();
    _backgroundTimer = null;
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
    await _syncService.dispose();
  }

  void _startBackgroundSync() {
    _backgroundTimer?.cancel();
    _backgroundTimer = Timer.periodic(backgroundInterval, (_) {
      _syncIfAuthenticated('background');
    });
  }

  void _syncIfAuthenticated(String reason) {
    if (!_authenticated) {
      _logger.info(
        AppLogger.sync,
        'sync skipped reason=$reason authenticated=false',
      );
      return;
    }
    _logger.info(AppLogger.sync, 'sync trigger reason=$reason');
    unawaited(_syncService.sync());
  }
}
