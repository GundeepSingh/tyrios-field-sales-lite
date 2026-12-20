import 'dart:io';

import 'package:core_common/core_common.dart';
import 'package:core_network/core_network.dart';
import 'package:core_storage/core_storage.dart';
import 'package:core_sync/core_sync.dart';
import 'package:dio/dio.dart';
import 'package:feature_auth/feature_auth.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tyrios_lite/di/injection.dart';

import '../helpers/fake_connectivity_monitor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory hiveDir;

  setUp(() async {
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

  test('registers infrastructure as singletons', () {
    expect(sl<AppConfig>(), same(sl<AppConfig>()));
    expect(sl<HiveStorage>(), same(sl<HiveStorage>()));
    expect(sl<FlutterSecureStorage>(), same(sl<FlutterSecureStorage>()));
    expect(sl<TokenStore>(), same(sl<TokenStore>()));
    expect(sl<SessionExpiryNotifier>(), same(sl<SessionExpiryNotifier>()));
    expect(sl<MockApi>(), same(sl<MockApi>()));
    expect(sl<Dio>(), same(sl<Dio>()));
  });

  test('registers repositories as lazy singletons', () {
    expect(sl<AuthRepository>(), same(sl<AuthRepository>()));
    expect(sl<LeadRepository>(), same(sl<LeadRepository>()));
    expect(sl<LeadCacheRepository>(), same(sl<LeadCacheRepository>()));
    expect(sl<SyncQueueRepository>(), same(sl<SyncQueueRepository>()));
    expect(sl<SyncRecordRepository>(), same(sl<SyncRecordRepository>()));
    expect(sl<SyncService>(), same(sl<SyncService>()));
    expect(sl<SyncCoordinator>(), same(sl<SyncCoordinator>()));
    expect(sl<ConnectivityCubit>(), same(sl<ConnectivityCubit>()));
  });

  test('registers blocs as factories', () {
    expect(sl<AuthBloc>(), isNot(same(sl<AuthBloc>())));
    expect(sl<LeadListBloc>(), isNot(same(sl<LeadListBloc>())));
    expect(
      sl<LeadFormBloc>(
        param1: const LeadActor(userId: 'rep-1', isManager: false),
      ),
      isNot(
        same(
          sl<LeadFormBloc>(
            param1: const LeadActor(userId: 'rep-1', isManager: false),
          ),
        ),
      ),
    );
  });
}
