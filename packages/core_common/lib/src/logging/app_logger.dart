import 'dart:developer' as developer;

/// Structured app logs for local writes and sync. Never pass secrets.
class AppLogger {
  const AppLogger({this.enabled = true});

  static const leads = 'tyrios.leads';
  static const sync = 'tyrios.sync';
  static const auth = 'tyrios.auth';
  static const dio = 'tyrios.dio';

  final bool enabled;

  void info(String name, String message) {
    if (!enabled) {
      return;
    }
    developer.log(message, name: name);
  }

  void error(
    String name,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (!enabled) {
      return;
    }
    developer.log(
      message,
      name: name,
      error: error,
      stackTrace: stackTrace,
      level: 1000,
    );
  }
}
