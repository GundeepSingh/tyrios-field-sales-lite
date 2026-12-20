/// Online/offline contract so the engine can be tested without plugins.
abstract class ConnectivityMonitor {
  Future<bool> get isOnline;

  Stream<bool> get onStatusChanged;
}
