/// Entity-specific mapping and API calls. The engine owns queueing and sync.
abstract class SyncEntityAdapter {
  String get entityType;

  String idOf(Map<String, dynamic> payload);

  DateTime updatedAtOf(Map<String, dynamic> payload);

  Future<Map<String, dynamic>?> readLocal(String id);

  Future<List<Map<String, dynamic>>> readAllLocal();

  /// Writes server or post-upload data. Must never enqueue a sync operation.
  Future<void> updateItemSync(Map<String, dynamic> payload);

  Future<void> deleteLocal(String id);

  Future<Map<String, dynamic>> createRemote(Map<String, dynamic> payload);

  Future<Map<String, dynamic>> updateRemote(Map<String, dynamic> payload);

  Future<void> deleteRemote(String id);

  Future<List<Map<String, dynamic>>> pullRemote();
}
