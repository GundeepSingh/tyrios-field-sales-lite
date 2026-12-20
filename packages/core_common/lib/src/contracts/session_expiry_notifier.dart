import 'dart:async';

/// Broadcasts a failed token refresh so presentation can log the user out.
/// Network depends on this contract and never imports a feature package.
class SessionExpiryNotifier {
  final StreamController<void> _controller = StreamController<void>.broadcast();

  Stream<void> get onExpired => _controller.stream;

  void notifyExpired() {
    if (!_controller.isClosed) {
      _controller.add(null);
    }
  }

  Future<void> dispose() => _controller.close();
}
