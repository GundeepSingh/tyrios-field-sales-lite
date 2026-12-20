import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';

import '../models/lead_record.dart';
import '../models/sync_entry.dart';
import '../models/sync_record.dart';
import 'adapters/lead_record_adapter.dart';
import 'adapters/sync_entry_adapter.dart';
import 'adapters/sync_record_adapter.dart';
import 'hive_boxes.dart';

/// Initializes Hive and opens boxes lazily on first use.
class HiveStorage {
  bool _initialized = false;

  Future<void> init({String? path}) async {
    if (_initialized) {
      return;
    }

    final storagePath = path ?? (await getApplicationDocumentsDirectory()).path;
    Hive.init(storagePath);
    _registerAdapters();
    _initialized = true;
  }

  bool isBoxOpen(String name) => Hive.isBoxOpen(name);

  Future<Box<T>> openBox<T>(String name) async {
    _ensureInitialized();
    if (Hive.isBoxOpen(name)) {
      return Hive.box<T>(name);
    }
    return Hive.openBox<T>(name);
  }

  Future<Box<LeadRecord>> leadsBox() => openBox<LeadRecord>(HiveBoxes.leads);

  Future<Box<SyncEntry>> syncQueueBox() =>
      openBox<SyncEntry>(HiveBoxes.syncQueue);

  Future<Box<SyncRecord>> syncMetaBox() =>
      openBox<SyncRecord>(HiveBoxes.syncMeta);

  Future<void> clear() async {
    final leads = await leadsBox();
    final queue = await syncQueueBox();
    final meta = await syncMetaBox();
    await Future.wait([leads.clear(), queue.clear(), meta.clear()]);
  }

  Future<void> dispose() async {
    await Hive.close();
    _initialized = false;
  }

  void _registerAdapters() {
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(LeadRecordAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(SyncEntryAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(SyncRecordAdapter());
    }
  }

  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError('HiveStorage.init() must be called before use.');
    }
  }
}
