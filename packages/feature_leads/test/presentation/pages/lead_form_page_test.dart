import 'package:bloc_test/bloc_test.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLeadFormBloc extends MockBloc<LeadFormEvent, LeadFormState>
    implements LeadFormBloc {}

void main() {
  late MockLeadFormBloc bloc;

  final draft = Lead(
    id: '',
    name: '',
    company: '',
    phone: '',
    status: LeadStatus.newLead,
    assignedTo: 'rep-1',
    version: 1,
    updatedAt: DateTime.utc(2026, 4),
  );

  setUpAll(() {
    registerFallbackValue(const LeadFormSubmitted());
    registerFallbackValue(const LeadFormNameChanged(''));
    registerFallbackValue(const LeadFormCompanyChanged(''));
    registerFallbackValue(const LeadFormPhoneChanged(''));
    registerFallbackValue(const LeadFormStatusChanged(LeadStatus.newLead));
  });

  setUp(() {
    bloc = MockLeadFormBloc();
    when(() => bloc.state).thenReturn(LeadFormState.ready(lead: draft));
  });

  Future<void> pumpForm(
    WidgetTester tester, {
    LeadActor actor = const LeadActor(userId: 'rep-1', isManager: false),
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<LeadFormBloc>.value(
          value: bloc,
          child: LeadFormPage(actor: actor),
        ),
      ),
    );
  }

  testWidgets('shows validation errors from the bloc', (tester) async {
    when(() => bloc.state).thenReturn(
      LeadFormState(
        status: LeadFormStatus.ready,
        lead: draft,
        nameError: 'Name is required',
        companyError: 'Company is required',
        phoneError: 'Phone is required',
      ),
    );

    await pumpForm(tester);

    expect(find.text('Name is required'), findsOneWidget);
    expect(find.text('Company is required'), findsOneWidget);
    expect(find.text('Phone is required'), findsOneWidget);
  });

  testWidgets('shows a phone validation error from the bloc', (tester) async {
    when(() => bloc.state).thenReturn(
      LeadFormState(
        status: LeadFormStatus.ready,
        lead: draft.copyWith(name: 'Ada', company: 'Tyrios', phone: '12345'),
        phoneError: 'Enter a valid Indian mobile number',
      ),
    );

    await pumpForm(tester);

    expect(find.text('Enter a valid Indian mobile number'), findsOneWidget);
  });

  testWidgets('hides Won and Lost from a sales rep', (tester) async {
    await pumpForm(tester);
    await tester.tap(find.byType(DropdownButtonFormField<LeadStatus>));
    await tester.pumpAndSettle();

    expect(find.text('Won'), findsNothing);
    expect(find.text('Lost'), findsNothing);
    expect(find.text('Qualified'), findsWidgets);
  });

  testWidgets('shows Won and Lost for a manager', (tester) async {
    await pumpForm(
      tester,
      actor: const LeadActor(userId: 'manager-1', isManager: true),
    );
    await tester.tap(find.byType(DropdownButtonFormField<LeadStatus>));
    await tester.pumpAndSettle();

    expect(find.text('Won'), findsOneWidget);
    expect(find.text('Lost'), findsOneWidget);
  });

  Future<void> pumpEditingLead(
    WidgetTester tester, {
    required LeadActor actor,
    required LeadStatus status,
  }) async {
    final lead = Lead(
      id: 'lead-1',
      name: 'Ada',
      company: 'Tyrios',
      phone: '9876543210',
      status: status,
      assignedTo: 'rep-1',
      version: 1,
      updatedAt: DateTime.utc(2026, 4),
    );
    whenListen(
      bloc,
      Stream<LeadFormState>.fromIterable([
        const LeadFormState.loading(),
        LeadFormState.ready(lead: lead, originalStatus: status),
      ]),
      initialState: const LeadFormState.loading(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<LeadFormBloc>.value(
          value: bloc,
          child: LeadFormPage(actor: actor, leadId: lead.id),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lets a sales rep edit status on an open lead', (tester) async {
    await pumpEditingLead(
      tester,
      actor: const LeadActor(userId: 'rep-1', isManager: false),
      status: LeadStatus.qualified,
    );

    final dropdown = tester.widget<DropdownButtonFormField<LeadStatus>>(
      find.byType(DropdownButtonFormField<LeadStatus>),
    );
    expect(dropdown.onChanged, isNotNull);

    await tester.tap(find.byType(DropdownButtonFormField<LeadStatus>));
    await tester.pumpAndSettle();
    expect(find.text('Contacted'), findsWidgets);
  });

  testWidgets('disables status for a sales rep when the lead is already Won', (
    tester,
  ) async {
    await pumpEditingLead(
      tester,
      actor: const LeadActor(userId: 'rep-1', isManager: false),
      status: LeadStatus.won,
    );

    expect(find.text('Won'), findsOneWidget);
    final dropdown = tester.widget<DropdownButtonFormField<LeadStatus>>(
      find.byType(DropdownButtonFormField<LeadStatus>),
    );
    expect(dropdown.onChanged, isNull);

    await tester.tap(find.byType(DropdownButtonFormField<LeadStatus>));
    await tester.pumpAndSettle();
    expect(find.text('Contacted'), findsNothing);
  });

  testWidgets('disables status for a sales rep when the lead is already Lost', (
    tester,
  ) async {
    await pumpEditingLead(
      tester,
      actor: const LeadActor(userId: 'rep-1', isManager: false),
      status: LeadStatus.lost,
    );

    final dropdown = tester.widget<DropdownButtonFormField<LeadStatus>>(
      find.byType(DropdownButtonFormField<LeadStatus>),
    );
    expect(dropdown.onChanged, isNull);
  });

  testWidgets('lets a manager edit status on a Won lead', (tester) async {
    await pumpEditingLead(
      tester,
      actor: const LeadActor(userId: 'manager-1', isManager: true),
      status: LeadStatus.won,
    );

    final dropdown = tester.widget<DropdownButtonFormField<LeadStatus>>(
      find.byType(DropdownButtonFormField<LeadStatus>),
    );
    expect(dropdown.onChanged, isNotNull);
  });

  testWidgets('sends field updates and submit through the bloc', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Ada');
    await tester.enterText(find.byType(TextFormField).at(1), 'Tyrios');
    await tester.enterText(find.byType(TextFormField).at(2), '9876543210');
    await tester.tap(find.text('Save'));
    await tester.pump();

    verify(() => bloc.add(const LeadFormNameChanged('Ada'))).called(1);
    verify(() => bloc.add(const LeadFormCompanyChanged('Tyrios'))).called(1);
    verify(() => bloc.add(const LeadFormPhoneChanged('9876543210'))).called(1);
    verify(() => bloc.add(const LeadFormSubmitted())).called(1);
  });
}
