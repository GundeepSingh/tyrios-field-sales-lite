enum SyncOperation { create, update, delete }

extension SyncOperationX on SyncOperation {
  String get wireName => name;

  static SyncOperation parse(String value) {
    return SyncOperation.values.firstWhere(
      (operation) => operation.name == value,
      orElse: () => SyncOperation.update,
    );
  }
}
