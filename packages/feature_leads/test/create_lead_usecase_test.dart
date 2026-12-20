import 'package:feature_leads/feature_leads.dart';
import 'package:feature_leads/src/domain/sync/lead_sync_ports.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_lead_actor_reader.dart';

void main() {
  test('writes locally and enqueues without waiting for sync', () async {
    final repository = MemoryLeadRepository();
    final outbox = MemoryLeadOutbox();
    final scheduler = RecordingScheduler();
    final useCase = CreateLeadUseCase(
      repository: repository,
      outbox: outbox,
      syncScheduler: scheduler,
      actorReader: FakeLeadActorReader(
        actor: const LeadActor(userId: 'rep-1', isManager: false),
      ),
      clock: () => DateTime.utc(2026, 4),
    );

    final lead = await useCase(
      const CreateLeadParams(
        name: 'Ada',
        company: 'Tyrios',
        phone: '9999999999',
        assignedTo: 'rep-1',
      ),
    );

    expect(repository.leads[lead.id]?.name, 'Ada');
    expect(outbox.entries, hasLength(1));
    expect(outbox.entries.single.mutation, LeadMutation.create);
    expect(scheduler.scheduled, 1);
  });
}

class MemoryLeadRepository implements LeadRepository {
  final Map<String, Lead> leads = {};

  @override
  Future<void> deleteLocal(String id) async => leads.remove(id);

  @override
  Future<Lead?> getById(String id) async => leads[id];

  @override
  Future<LeadPage> getLeads({required int page, String query = ''}) async {
    return LeadPage(
      items: leads.values.toList(),
      page: page,
      total: leads.length,
    );
  }

  @override
  Future<void> saveLocal(Lead lead) async => leads[lead.id] = lead;

  @override
  Stream<List<Lead>> watchLeads({String query = ''}) async* {
    yield leads.values.toList();
  }
}

class MemoryLeadOutbox implements LeadOutbox {
  final List<({String leadId, LeadMutation mutation})> entries = [];

  @override
  Future<void> enqueue({
    required String leadId,
    required LeadMutation mutation,
    required Map<String, dynamic> payload,
  }) async {
    entries.add((leadId: leadId, mutation: mutation));
  }
}

class RecordingScheduler implements SyncScheduler {
  int scheduled = 0;

  @override
  void schedule() => scheduled += 1;

  @override
  Future<bool> refresh() async => true;
}
