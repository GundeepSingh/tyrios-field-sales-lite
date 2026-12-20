import 'dart:async';

import '../connectivity/connectivity_monitor.dart';
import 'sync_service.dart';

/// Owns automatic sync across auth, connectivity, and app lifecycle.
/// Sync always runs in the background and never gates the UI.
class SyncCoordinator {
  SyncCoordinator({
    required SyncService syncService,
    required ConnectivityMonitor connectivityMonitor,
    this.backgroundInterval = const Duration(minutes: 5),
  }) : _syncService = syncService,
       _connectivityMonitor = connectivityMonitor;

  final SyncService _syncService;
  final ConnectivityMonitor _connectivityMonitor;
  final Duration backgroundInterval;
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
    _connectivitySubscription = _connectivityMonitor.onStatusChanged.listen((
      online,
    ) {
      final reconnected = online && !_wasOnline;
      _wasOnline = online;
      if (reconnected) {
        _syncIfAuthenticated();
      }
    });
  }

  void onAuthenticated() {
    _authenticated = true;
    _startBackgroundSync();
    _syncIfAuthenticated();
  }

  void onUnauthenticated() {
    _authenticated = false;
    _backgroundTimer?.cancel();
    _backgroundTimer = null;
    _syncService.cancelRetry();
  }

  void onAppResumed() {
    _syncIfAuthenticated();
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
      _syncIfAuthenticated();
    });
  }

  void _syncIfAuthenticated() {
    if (!_authenticated) {
      return;
    }
    unawaited(_syncService.sync());
  }
}
