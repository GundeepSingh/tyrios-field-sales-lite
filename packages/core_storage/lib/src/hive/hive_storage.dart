import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';

/// Owns Hive initialization and named boxes used by the app.
class HiveStorage {
  static const leadsBoxName = 'leads';
  static const syncQueueBoxName = 'sync_queue';

  Future<void> init({String? path}) async {
    final storagePath = path ?? (await getApplicationDocumentsDirectory()).path;
    Hive.init(storagePath);
    await Future.wait([
      Hive.openBox<dynamic>(leadsBoxName),
      Hive.openBox<dynamic>(syncQueueBoxName),
    ]);
  }

  Box<dynamic> get leadsBox => Hive.box<dynamic>(leadsBoxName);

  Box<dynamic> get syncQueueBox => Hive.box<dynamic>(syncQueueBoxName);

  Future<void> clear() async {
    await leadsBox.clear();
    await syncQueueBox.clear();
  }

  Future<void> dispose() => Hive.close();
}
