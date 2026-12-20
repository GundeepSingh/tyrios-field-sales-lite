import 'dart:async';

import 'package:core_sync/core_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('emits the current status and later connectivity changes', () async {
    final monitor = _StreamMonitor(online: false);
    final cubit = ConnectivityCubit(monitor);

    await cubit.start();
    expect(cubit.state, isFalse);

    monitor.emit(true);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state, isTrue);

    await cubit.close();
    await monitor.dispose();
  });
}

class _StreamMonitor implements ConnectivityMonitor {
  _StreamMonitor({required this.online});

  bool online;
  final _controller = StreamController<bool>.broadcast();

  void emit(bool value) {
    online = value;
    _controller.add(value);
  }

  Future<void> dispose() => _controller.close();

  @override
  Future<bool> get isOnline async => online;

  @override
  Stream<bool> get onStatusChanged => _controller.stream;
}
