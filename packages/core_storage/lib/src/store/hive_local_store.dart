import 'package:hive_ce/hive.dart';

import '../hive/hive_storage.dart';
import 'local_store.dart';

/// Hive-backed [LocalStore]. The box opens on the first operation.
class HiveLocalStore<T> implements LocalStore<T> {
  HiveLocalStore({required HiveStorage hiveStorage, required String boxName})
    : _hiveStorage = hiveStorage,
      _boxName = boxName;

  final HiveStorage _hiveStorage;
  final String _boxName;

  @override
  Future<T?> read(String key) async {
    final box = await _box();
    return box.get(key);
  }

  @override
  Future<List<T>> readAll() async {
    final box = await _box();
    return box.values.toList(growable: false);
  }

  @override
  Future<void> write(String key, T value) async {
    final box = await _box();
    await box.put(key, value);
  }

  @override
  Future<void> writeAll(Map<String, T> values) async {
    final box = await _box();
    await box.putAll(values);
  }

  @override
  Future<void> delete(String key) async {
    final box = await _box();
    await box.delete(key);
  }

  @override
  Future<void> clear() async {
    final box = await _box();
    await box.clear();
  }

  @override
  Stream<List<T>> watchAll() async* {
    final box = await _box();
    yield box.values.toList(growable: false);
    yield* box.watch().map((_) => box.values.toList(growable: false));
  }

  Future<Box<T>> _box() => _hiveStorage.openBox<T>(_boxName);
}
