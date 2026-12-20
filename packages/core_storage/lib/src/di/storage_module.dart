import 'package:core_common/core_common.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';

import '../hive/hive_storage.dart';
import '../secure/secure_token_store.dart';

Future<void> registerStorageModule(GetIt sl, {String? hivePath}) async {
  final hiveStorage = HiveStorage();
  await hiveStorage.init(path: hivePath);

  sl
    ..registerSingleton<HiveStorage>(hiveStorage)
    ..registerLazySingleton<FlutterSecureStorage>(
      () => const FlutterSecureStorage(),
    )
    ..registerLazySingleton<TokenStore>(
      () => SecureTokenStore(sl<FlutterSecureStorage>()),
    );
}
