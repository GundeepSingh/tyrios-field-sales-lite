import 'dart:async';

import '../connectivity/connectivity_monitor.dart';
import 'sync_service.dart';

/// Starts sync after login, authenticated launch, and reconnect.
/// Sync runs in the background and never gates UI.
class SyncCoordinator {
  SyncCoordinator({
    required SyncService syncService,
    required ConnectivityMonitor connectivityMonitor,
  }) : _syncService = syncService,
       _connectivityMonitor = connectivityMonitor;

  final SyncService _syncService;
  final ConnectivityMonitor _connectivityMonitor;
  StreamSubscription<bool>? _connectivitySubscription;
  bool _wasOnline = true;

  void start() {
    _connectivitySubscription ??= _connectivityMonitor.onStatusChanged.listen((
      online,
    ) {
      if (online && !_wasOnline) {
        unawaited(_syncService.sync());
      }
      _wasOnline = online;
    });
  }

  void onAuthenticated() {
    unawaited(_syncService.sync());
  }

  Future<void> dispose() async {
    await _connectivitySubscription?.cancel();
    await _syncService.dispose();
  }
}
