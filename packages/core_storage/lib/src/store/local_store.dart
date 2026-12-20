/// Generic persistence contract. Features depend on this, not on Hive types.
abstract class LocalStore<T> {
  Future<T?> read(String key);

  Future<List<T>> readAll();

  Future<void> write(String key, T value);

  Future<void> writeAll(Map<String, T> values);

  Future<void> delete(String key);

  Future<void> clear();

  /// Emits the current values, then every subsequent box change.
  Stream<List<T>> watchAll();
}
