/// Marker for the network package public API.
///
/// Dio setup and interceptors land here. Token persistence stays behind a
/// contract so this package does not depend on `core_storage`.
abstract final class CoreNetwork {
  static const packageName = 'core_network';
}
