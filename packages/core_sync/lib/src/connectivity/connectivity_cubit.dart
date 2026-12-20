import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'connectivity_monitor.dart';

/// App-wide online flag. `true` means the device currently has a network path.
class ConnectivityCubit extends Cubit<bool> {
  ConnectivityCubit(this._monitor) : super(true);

  final ConnectivityMonitor _monitor;
  StreamSubscription<bool>? _subscription;

  Future<void> start() async {
    emit(await _monitor.isOnline);
    await _subscription?.cancel();
    _subscription = _monitor.onStatusChanged.listen(emit);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
