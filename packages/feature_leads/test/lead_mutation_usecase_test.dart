import 'package:feature_leads/feature_leads.dart';
import 'package:feature_leads/src/domain/lead_mutation_exception.dart';
import 'package:feature_leads/src/domain/sync/lead_sync_ports.dart';
import 'package:flutter_test/flutter_test.dart';

import 'create_lead_usecase_test.dart';
import 'helpers/fake_lead_actor_reader.dart';

void main() {
  late MemoryLeadRepository repository;
  late MemoryLeadOutbox outbox;
  late RecordingScheduler scheduler;
  late FakeLeadActorReader actorReader;

  final existing = Lead(
    id: 'lead-1',
    name: 'Ada',
    company: 'Tyrios',
    phone: '9876543210',
    status: LeadStatus.newLead,
    assignedTo: 'rep-1',
    version: 1,
    updatedAt: DateTime.utc(2026, 4),
  );

  setUp(() {
    repository = MemoryLeadRepository()..leads[existing.id] = existing;
    outbox = MemoryLeadOutbox();
    scheduler = RecordingScheduler();
    actorReader = FakeLeadActorReader(
      actor: const LeadActor(userId: 'rep-1', isManager: false),
    );
  });

  test('updates the local cache and enqueues an update', () async {
    final useCase = UpdateLeadUseCase(
      repository: repository,
      outbox: outbox,
      syncScheduler: scheduler,
      actorReader: actorReader,
      clock: () => DateTime.utc(2026, 4, 2),
    );

    final updated = await useCase(
      const UpdateLeadParams(id: 'lead-1', name: 'Ada Lovelace'),
    );

    expect(updated.name, 'Ada Lovelace');
    expect(repository.leads['lead-1']?.name, 'Ada Lovelace');
    expect(outbox.entries.single.mutation, LeadMutation.update);
    expect(scheduler.scheduled, 1);
  });

  test('deletes locally and enqueues a delete', () async {
    final useCase = DeleteLeadUseCase(
      repository: repository,
      outbox: outbox,
      syncScheduler: scheduler,
    );

    await useCase('lead-1');

    expect(repository.leads, isEmpty);
    expect(outbox.entries.single.mutation, LeadMutation.delete);
    expect(scheduler.scheduled, 1);
  });

  test('blocks a rep from marking a lead won', () async {
    final useCase = UpdateLeadUseCase(
      repository: repository,
      outbox: outbox,
      syncScheduler: scheduler,
      actorReader: actorReader,
    );

    expect(
      () =>
          useCase(const UpdateLeadParams(id: 'lead-1', status: LeadStatus.won)),
      throwsA(
        isA<LeadMutationException>().having(
          (error) => error.message,
          'message',
          'Only managers are allowed to set status won/lost. Please login as a manager',
        ),
      ),
    );
    expect(repository.leads['lead-1']?.status, LeadStatus.newLead);
    expect(outbox.entries, isEmpty);
  });

  test('lets a manager mark a lead won', () async {
    actorReader.actor = const LeadActor(userId: 'manager-1', isManager: true);
    final useCase = UpdateLeadUseCase(
      repository: repository,
      outbox: outbox,
      syncScheduler: scheduler,
      actorReader: actorReader,
    );

    final updated = await useCase(
      const UpdateLeadParams(id: 'lead-1', status: LeadStatus.won),
    );

    expect(updated.status, LeadStatus.won);
    expect(repository.leads['lead-1']?.status, LeadStatus.won);
    expect(outbox.entries.single.mutation, LeadMutation.update);
  });
}
