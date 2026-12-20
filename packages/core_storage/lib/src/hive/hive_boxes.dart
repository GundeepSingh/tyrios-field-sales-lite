/// Named Hive boxes. Boxes stay closed until the first read or write.
abstract final class HiveBoxes {
  static const leads = 'leads';
  static const syncQueue = 'sync_queue';
  static const syncMeta = 'sync_meta';
}
