import 'package:bloc_test/bloc_test.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:feature_leads/src/domain/usecases/get_lead_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockCreateLeadUseCase extends Mock implements CreateLeadUseCase {}

class MockUpdateLeadUseCase extends Mock implements UpdateLeadUseCase {}

class MockGetLeadUseCase extends Mock implements GetLeadUseCase {}

void main() {
  late MockCreateLeadUseCase createLeadUseCase;
  late MockUpdateLeadUseCase updateLeadUseCase;
  late MockGetLeadUseCase getLeadUseCase;

  const actor = LeadActor(userId: 'rep-1', isManager: false);
  final existing = Lead(
    id: 'lead-1',
    name: 'Ada',
    company: 'Tyrios',
    phone: '9876543210',
    status: LeadStatus.won,
    assignedTo: 'rep-1',
    version: 1,
    updatedAt: DateTime.utc(2026, 4),
  );

  setUpAll(() {
    registerFallbackValue(
      const CreateLeadParams(name: '', company: '', phone: '', assignedTo: ''),
    );
    registerFallbackValue(const UpdateLeadParams(id: ''));
  });

  setUp(() {
    createLeadUseCase = MockCreateLeadUseCase();
    updateLeadUseCase = MockUpdateLeadUseCase();
    getLeadUseCase = MockGetLeadUseCase();
  });

  LeadFormBloc buildBloc({String? leadId}) {
    return LeadFormBloc(
      createLeadUseCase: createLeadUseCase,
      updateLeadUseCase: updateLeadUseCase,
      getLeadUseCase: getLeadUseCase,
      actor: actor,
      leadId: leadId,
      clock: () => DateTime.utc(2026, 4),
    );
  }

  blocTest<LeadFormBloc, LeadFormState>(
    'starts create with an empty lead entity',
    build: buildBloc,
    verify: (bloc) {
      expect(bloc.state.status, LeadFormStatus.ready);
      expect(bloc.state.lead?.name, '');
      expect(bloc.state.lead?.status, LeadStatus.newLead);
      expect(bloc.state.lead?.assignedTo, 'rep-1');
    },
  );

  blocTest<LeadFormBloc, LeadFormState>(
    'writes field updates into the lead entity',
    build: buildBloc,
    act: (bloc) {
      bloc
        ..add(const LeadFormNameChanged('Ada'))
        ..add(const LeadFormCompanyChanged('Tyrios'))
        ..add(const LeadFormPhoneChanged('9876543210'))
        ..add(const LeadFormStatusChanged(LeadStatus.qualified));
    },
    verify: (bloc) {
      expect(bloc.state.lead?.name, 'Ada');
      expect(bloc.state.lead?.company, 'Tyrios');
      expect(bloc.state.lead?.phone, '9876543210');
      expect(bloc.state.lead?.status, LeadStatus.qualified);
    },
  );

  blocTest<LeadFormBloc, LeadFormState>(
    'keeps validation in the bloc and does not save',
    build: buildBloc,
    act: (bloc) => bloc.add(const LeadFormSubmitted()),
    verify: (bloc) {
      expect(bloc.state.nameError, 'Name is required');
      expect(bloc.state.companyError, 'Company is required');
      expect(bloc.state.phoneError, 'Phone is required');
      verifyNever(() => createLeadUseCase(any()));
    },
  );

  blocTest<LeadFormBloc, LeadFormState>(
    'loads the existing lead entity for edit',
    build: () {
      when(() => getLeadUseCase('lead-1')).thenAnswer((_) async => existing);
      return buildBloc(leadId: 'lead-1');
    },
    act: (bloc) => bloc.add(const LeadFormStarted()),
    expect: () => [
      const LeadFormState.loading(),
      LeadFormState.ready(lead: existing, originalStatus: LeadStatus.won),
    ],
  );

  blocTest<LeadFormBloc, LeadFormState>(
    'ignores status changes when a rep edits a Won lead',
    build: () {
      when(() => getLeadUseCase('lead-1')).thenAnswer((_) async => existing);
      return buildBloc(leadId: 'lead-1');
    },
    act: (bloc) async {
      bloc.add(const LeadFormStarted());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const LeadFormStatusChanged(LeadStatus.qualified));
    },
    verify: (bloc) {
      expect(bloc.state.lead?.status, LeadStatus.won);
    },
  );
}
