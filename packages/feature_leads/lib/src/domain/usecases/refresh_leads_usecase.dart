import '../sync/lead_sync_ports.dart';

/// Pulls latest server data after uploading pending local changes.
class RefreshLeadsUseCase {
  const RefreshLeadsUseCase(this._syncScheduler);

  final SyncScheduler _syncScheduler;

  Future<bool> call() => _syncScheduler.refresh();
}
