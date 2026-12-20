import 'package:core_common/core_common.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../hive/hive_boxes.dart';
import '../hive/hive_storage.dart';
import '../models/lead_record.dart';
import '../models/sync_entry.dart';
import '../models/sync_record.dart';
import '../repositories/lead_cache_repository.dart';
import '../repositories/lead_cache_repository_impl.dart';
import '../repositories/sync_queue_repository.dart';
import '../repositories/sync_queue_repository_impl.dart';
import '../repositories/sync_record_repository.dart';
import '../repositories/sync_record_repository_impl.dart';
import '../secure/secure_token_store.dart';
import '../store/hive_local_store.dart';
import '../store/local_store.dart';

Future<void> registerStorageModule(GetIt sl, {String? hivePath}) async {
  final hiveStorage = HiveStorage();
  await hiveStorage.init(path: hivePath);

  sl
    ..registerSingleton<HiveStorage>(hiveStorage)
    ..registerLazySingleton<LocalStore<LeadRecord>>(
      () => HiveLocalStore<LeadRecord>(
        hiveStorage: hiveStorage,
        boxName: HiveBoxes.leads,
      ),
    )
    ..registerLazySingleton<LocalStore<SyncEntry>>(
      () => HiveLocalStore<SyncEntry>(
        hiveStorage: hiveStorage,
        boxName: HiveBoxes.syncQueue,
      ),
    )
    ..registerLazySingleton<LocalStore<SyncRecord>>(
      () => HiveLocalStore<SyncRecord>(
        hiveStorage: hiveStorage,
        boxName: HiveBoxes.syncMeta,
      ),
    )
    ..registerLazySingleton<LeadCacheRepository>(
      () => LeadCacheRepositoryImpl(sl<LocalStore<LeadRecord>>()),
    )
    ..registerLazySingleton<SyncQueueRepository>(
      () => SyncQueueRepositoryImpl(sl<LocalStore<SyncEntry>>()),
    )
    ..registerLazySingleton<SyncRecordRepository>(
      () => SyncRecordRepositoryImpl(sl<LocalStore<SyncRecord>>()),
    )
    ..registerLazySingleton<FlutterSecureStorage>(
      () => const FlutterSecureStorage(),
    )
    ..registerLazySingleton<TokenStore>(
      () => SecureTokenStore(sl<FlutterSecureStorage>()),
    );
}
