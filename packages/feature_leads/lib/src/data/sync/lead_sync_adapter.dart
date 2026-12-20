import 'package:core_common/core_common.dart';
import 'package:core_sync/core_sync.dart';

import '../datasources/lead_local_datasource.dart';
import '../datasources/lead_remote_datasource.dart';
import '../models/lead_model.dart';

/// Lead mapping and API calls. Queueing and conflict policy stay in the engine.
class LeadSyncAdapter implements SyncEntityAdapter {
  const LeadSyncAdapter({
    required LeadLocalDataSource localDataSource,
    required LeadRemoteDataSource remoteDataSource,
    AppLogger logger = const AppLogger(),
  }) : _localDataSource = localDataSource,
       _remoteDataSource = remoteDataSource,
       _logger = logger;

  final LeadLocalDataSource _localDataSource;
  final LeadRemoteDataSource _remoteDataSource;
  final AppLogger _logger;

  @override
  String get entityType => 'lead';

  @override
  String idOf(Map<String, dynamic> payload) => payload['id'] as String;

  @override
  DateTime updatedAtOf(Map<String, dynamic> payload) {
    return DateTime.parse(payload['updatedAt'] as String);
  }

  @override
  Future<Map<String, dynamic>?> readLocal(String id) async {
    final lead = await _localDataSource.readById(id);
    return lead?.toJson();
  }

  @override
  Future<List<Map<String, dynamic>>> readAllLocal() async {
    final leads = await _localDataSource.readLeads();
    return leads.map((lead) => lead.toJson()).toList(growable: false);
  }

  @override
  Future<void> updateItemSync(Map<String, dynamic> payload) {
    return _localDataSource.upsert(LeadModel.fromJson(payload));
  }

  @override
  Future<void> deleteLocal(String id) => _localDataSource.delete(id);

  @override
  Future<Map<String, dynamic>> createRemote(
    Map<String, dynamic> payload,
  ) async {
    final created = await _remoteDataSource.createLead(payload);
    return created.toJson();
  }

  @override
  Future<Map<String, dynamic>> updateRemote(
    Map<String, dynamic> payload,
  ) async {
    try {
      final updated = await _remoteDataSource.updateLead(payload);
      return updated.toJson();
    } on LeadConflictException catch (conflict) {
      return _resolveConflict(payload, conflict.serverLead);
    }
  }

  @override
  Future<void> deleteRemote(String id) => _remoteDataSource.deleteLead(id);

  @override
  Future<List<Map<String, dynamic>>> pullRemote() async {
    final leads = await _remoteDataSource.getAllLeads();
    return leads.map((lead) => lead.toJson()).toList(growable: false);
  }

  Future<Map<String, dynamic>> _resolveConflict(
    Map<String, dynamic> localPayload,
    LeadModel serverLead,
  ) async {
    final localUpdatedAt = updatedAtOf(localPayload);
    final id = idOf(localPayload);
    if (serverLead.updatedAt.isAfter(localUpdatedAt)) {
      _logger.info(
        AppLogger.sync,
        'conflict id=$id winner=server '
        'local=${localUpdatedAt.toUtc().toIso8601String()} '
        'server=${serverLead.updatedAt.toUtc().toIso8601String()}',
      );
      return serverLead.toJson();
    }

    _logger.info(
      AppLogger.sync,
      'conflict id=$id winner=local retryVersion=${serverLead.version} '
      'local=${localUpdatedAt.toUtc().toIso8601String()} '
      'server=${serverLead.updatedAt.toUtc().toIso8601String()}',
    );
    final retryPayload = Map<String, dynamic>.from(localPayload)
      ..['version'] = serverLead.version;
    final updated = await _remoteDataSource.updateLead(retryPayload);
    return updated.toJson();
  }
}
