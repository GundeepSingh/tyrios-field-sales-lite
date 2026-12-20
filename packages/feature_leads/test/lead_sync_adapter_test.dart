import 'package:core_storage/core_storage.dart';
import 'package:dio/dio.dart';
import 'package:feature_leads/src/data/datasources/lead_local_datasource.dart';
import 'package:feature_leads/src/data/datasources/lead_remote_datasource.dart';
import 'package:feature_leads/src/data/models/lead_model.dart';
import 'package:feature_leads/src/data/sync/lead_sync_adapter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemoryLeadCache cache;
  late FakeLeadRemote remote;
  late LeadSyncAdapter adapter;

  LeadModel lead({
    required String name,
    required DateTime updatedAt,
    int version = 1,
  }) {
    return LeadModel(
      id: 'lead-1',
      name: name,
      company: 'Tyrios',
      phone: '9999999999',
      status: 'qualified',
      assignedTo: 'rep-1',
      version: version,
      updatedAt: updatedAt,
    );
  }

  setUp(() {
    cache = MemoryLeadCache();
    remote = FakeLeadRemote();
    adapter = LeadSyncAdapter(
      localDataSource: LeadLocalDataSource(cache),
      remoteDataSource: remote,
    );
  });

  test('conflict resolution keeps a newer server lead', () async {
    remote.conflict = lead(
      name: 'Server',
      updatedAt: DateTime.utc(2026, 4, 3),
      version: 4,
    );

    final resolved = await adapter.updateRemote(
      lead(name: 'Local', updatedAt: DateTime.utc(2026, 4, 2)).toJson(),
    );

    expect(resolved['name'], 'Server');
    expect(remote.updateCalls, 1);
  });

  test(
    'conflict resolution retries a newer local lead with the server version',
    () async {
      remote.conflict = lead(
        name: 'Server',
        updatedAt: DateTime.utc(2026, 4, 2),
        version: 4,
      );
      remote.retryResult = lead(
        name: 'Local',
        updatedAt: DateTime.utc(2026, 4, 3),
        version: 5,
      );

      final resolved = await adapter.updateRemote(
        lead(
          name: 'Local',
          updatedAt: DateTime.utc(2026, 4, 3),
          version: 2,
        ).toJson(),
      );

      expect(resolved['name'], 'Local');
      expect(resolved['version'], 5);
      expect(remote.updateCalls, 2);
      expect(remote.lastPayload?['version'], 4);
    },
  );

  test('updateItemSync writes the local cache without a remote call', () async {
    await adapter.updateItemSync(
      lead(name: 'Pulled', updatedAt: DateTime.utc(2026, 4)).toJson(),
    );

    expect((await cache.getById('lead-1'))?.name, 'Pulled');
    expect(remote.updateCalls, 0);
  });
}

class FakeLeadRemote extends LeadRemoteDataSource {
  FakeLeadRemote() : super(Dio());

  LeadModel? conflict;
  LeadModel? retryResult;
  Map<String, dynamic>? lastPayload;
  int updateCalls = 0;

  @override
  Future<LeadModel> updateLead(Map<String, dynamic> payload) async {
    updateCalls += 1;
    lastPayload = payload;
    final pendingConflict = conflict;
    if (pendingConflict != null && updateCalls == 1) {
      throw LeadConflictException(pendingConflict);
    }
    return retryResult ?? LeadModel.fromJson(payload);
  }
}

class MemoryLeadCache implements LeadCacheRepository {
  final Map<String, LeadRecord> _leads = {};

  @override
  Future<void> clear() async => _leads.clear();

  @override
  Future<void> delete(String id) async => _leads.remove(id);

  @override
  Future<List<LeadRecord>> getAll() async => _leads.values.toList();

  @override
  Future<LeadRecord?> getById(String id) async => _leads[id];

  @override
  Future<void> replaceAll(List<LeadRecord> leads) async {
    _leads
      ..clear()
      ..addEntries(leads.map((lead) => MapEntry(lead.id, lead)));
  }

  @override
  Future<void> upsert(LeadRecord lead) async => _leads[lead.id] = lead;

  @override
  Stream<List<LeadRecord>> watchAll() async* {
    yield await getAll();
  }
}
