import 'package:bloc_test/bloc_test.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:feature_leads/src/domain/sync/lead_sync_ports.dart';
import 'package:feature_leads/src/domain/usecases/refresh_leads_usecase.dart';
import 'package:feature_leads/src/domain/usecases/watch_leads_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemoryLeadRepository repository;
  late FakeSyncScheduler scheduler;
  late FakeNetworkStatusMonitor network;

  Lead lead(int index) {
    return Lead(
      id: 'lead-$index',
      name: 'Lead $index',
      company: 'Tyrios',
      phone: '9999999999',
      status: LeadStatus.newLead,
      assignedTo: 'rep-1',
      version: 1,
      updatedAt: DateTime.utc(2026, 4, 1, 0, index),
    );
  }

  LeadListBloc buildBloc() {
    return LeadListBloc(
      watchLeadsUseCase: WatchLeadsUseCase(repository),
      refreshLeadsUseCase: RefreshLeadsUseCase(scheduler),
      networkStatusMonitor: network,
      searchDebounce: Duration.zero,
    );
  }

  setUp(() {
    repository = MemoryLeadRepository([for (var i = 1; i <= 25; i++) lead(i)]);
    scheduler = FakeSyncScheduler();
    network = FakeNetworkStatusMonitor();
  });

  blocTest<LeadListBloc, LeadListState>(
    'shows the first cached page after start',
    build: buildBloc,
    act: (bloc) => bloc.add(const LeadListStarted()),
    wait: const Duration(milliseconds: 20),
    verify: (bloc) {
      expect(bloc.state.status, LeadListStatus.success);
      expect(bloc.state.leads, hasLength(20));
      expect(bloc.state.hasMore, isTrue);
    },
  );

  blocTest<LeadListBloc, LeadListState>(
    'loads the next page of cached leads',
    build: buildBloc,
    act: (bloc) async {
      bloc.add(const LeadListStarted());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      bloc.add(const LeadListNextPageRequested());
    },
    wait: const Duration(milliseconds: 20),
    verify: (bloc) {
      expect(bloc.state.leads, hasLength(25));
      expect(bloc.state.hasMore, isFalse);
      expect(bloc.state.page, 2);
    },
  );

  blocTest<LeadListBloc, LeadListState>(
    'filters cached leads by name',
    build: buildBloc,
    act: (bloc) async {
      bloc.add(const LeadListStarted());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      bloc.add(const LeadListSearchChanged('Lead 25'));
    },
    wait: const Duration(milliseconds: 20),
    verify: (bloc) {
      expect(bloc.state.query, 'Lead 25');
      expect(bloc.state.leads.single.name, 'Lead 25');
    },
  );

  blocTest<LeadListBloc, LeadListState>(
    'keeps cached leads when refresh fails',
    build: buildBloc,
    setUp: () => scheduler.succeeds = false,
    act: (bloc) => bloc.add(const LeadListStarted()),
    wait: const Duration(milliseconds: 20),
    verify: (bloc) {
      expect(bloc.state.status, LeadListStatus.success);
      expect(bloc.state.leads, isNotEmpty);
    },
  );

  blocTest<LeadListBloc, LeadListState>(
    'emits empty when the cache and sync have no leads',
    build: buildBloc,
    setUp: () => repository.leads = [],
    act: (bloc) => bloc.add(const LeadListStarted()),
    wait: const Duration(milliseconds: 20),
    verify: (bloc) {
      expect(bloc.state.status, LeadListStatus.empty);
    },
  );

  blocTest<LeadListBloc, LeadListState>(
    'emits failure when the cache is empty and refresh fails',
    build: buildBloc,
    setUp: () {
      repository.leads = [];
      scheduler.succeeds = false;
    },
    act: (bloc) => bloc.add(const LeadListStarted()),
    wait: const Duration(milliseconds: 20),
    verify: (bloc) {
      expect(bloc.state.status, LeadListStatus.failure);
    },
  );

  blocTest<LeadListBloc, LeadListState>(
    'marks the list offline when the device has no network',
    build: buildBloc,
    setUp: () => network.online = false,
    act: (bloc) => bloc.add(const LeadListStarted()),
    wait: const Duration(milliseconds: 20),
    verify: (bloc) {
      expect(bloc.state.isOffline, isTrue);
      expect(bloc.state.status, LeadListStatus.success);
    },
  );
}

class MemoryLeadRepository implements LeadRepository {
  MemoryLeadRepository(this.leads);

  List<Lead> leads;

  @override
  Future<void> deleteLocal(String id) async {}

  @override
  Future<Lead?> getById(String id) async => null;

  @override
  Future<LeadPage> getLeads({required int page, String query = ''}) async {
    final filtered = _filter(query);
    return LeadPage(items: filtered, page: page, total: filtered.length);
  }

  @override
  Future<void> saveLocal(Lead lead) async {}

  @override
  Stream<List<Lead>> watchLeads({String query = ''}) async* {
    yield _filter(query);
  }

  List<Lead> _filter(String query) {
    final search = query.trim().toLowerCase();
    if (search.isEmpty) {
      return List<Lead>.from(leads);
    }
    return leads
        .where((lead) => lead.name.toLowerCase().contains(search))
        .toList();
  }
}

class FakeSyncScheduler implements SyncScheduler {
  bool succeeds = true;

  @override
  Future<bool> refresh() async => succeeds;

  @override
  void schedule() {}
}

class FakeNetworkStatusMonitor implements NetworkStatusMonitor {
  bool online = true;

  @override
  Future<bool> get isOnline async => online;

  @override
  Stream<bool> get onStatusChanged => const Stream.empty();
}
