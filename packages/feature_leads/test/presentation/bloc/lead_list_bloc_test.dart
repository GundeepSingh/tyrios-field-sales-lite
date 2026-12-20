import 'package:bloc_test/bloc_test.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:feature_leads/src/domain/usecases/watch_leads_usecase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final lead = Lead(
    id: 'lead-1',
    name: 'Ada',
    company: 'Tyrios',
    phone: '9999999999',
    status: LeadStatus.newLead,
    assignedTo: 'rep-1',
    version: 1,
    updatedAt: DateTime.utc(2026, 4),
  );

  blocTest<LeadListBloc, LeadListState>(
    'emits leads from the local watch stream',
    build: () => LeadListBloc(
      watchLeadsUseCase: WatchLeadsUseCase(MemoryLeadRepository([lead])),
    ),
    act: (bloc) => bloc.add(const LeadListStarted()),
    expect: () => [
      const LeadListState.loading(),
      LeadListState.success([lead]),
    ],
  );
}

class MemoryLeadRepository implements LeadRepository {
  MemoryLeadRepository(this._leads);

  final List<Lead> _leads;

  @override
  Future<void> deleteLocal(String id) async {}

  @override
  Future<Lead?> getById(String id) async => null;

  @override
  Future<LeadPage> getLeads({required int page, String query = ''}) async {
    return LeadPage(items: _leads, page: page, total: _leads.length);
  }

  @override
  Future<void> saveLocal(Lead lead) async {}

  @override
  Stream<List<Lead>> watchLeads({String query = ''}) async* {
    yield _leads;
  }
}
