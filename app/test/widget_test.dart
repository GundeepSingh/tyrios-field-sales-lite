import 'dart:io';

import 'package:core_common/core_common.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tyrios_lite/di/injection.dart';
import 'package:tyrios_lite/main.dart';

import 'helpers/fake_connectivity_monitor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory hiveDir;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    hiveDir = await Directory.systemTemp.createTemp('tyrios_hive_');
    await configureDependencies(
      hivePath: hiveDir.path,
      connectivityMonitor: FakeConnectivityMonitor(),
    );
  });

  tearDown(() async {
    if (sl.isRegistered<SyncCoordinator>()) {
      await sl<SyncCoordinator>().dispose();
    }
    if (sl.isRegistered<ConnectivityCubit>()) {
      await sl<ConnectivityCubit>().close();
    }
    if (sl.isRegistered<HiveStorage>()) {
      await sl<HiveStorage>().dispose();
    }
    if (sl.isRegistered<SessionExpiryNotifier>()) {
      await sl<SessionExpiryNotifier>().dispose();
    }
    await sl.reset();
    if (hiveDir.existsSync()) {
      await hiveDir.delete(recursive: true);
    }
  });

  testWidgets('restores an empty session and shows login', (tester) async {
    await tester.pumpWidget(const TyriosApp());
    await tester.pumpAndSettle();

    expect(find.text('TYRIOS Dev Portal'), findsOneWidget);
    expect(find.text('TYRIOS Lite Dev'), findsNothing);
    expect(find.text('rep1@tyrios.test'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Offline'), findsNothing);
  });
}
