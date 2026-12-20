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

  setUpAll(() {
    registerFallbackValue(
      const LeadFormSubmitted(
        name: '',
        company: '',
        phone: '',
        status: LeadStatus.newLead,
      ),
    );
  });

  setUp(() {
    bloc = MockLeadFormBloc();
    when(() => bloc.state).thenReturn(const LeadFormState.ready());
  });

  Future<void> pumpForm(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<LeadFormBloc>.value(
          value: bloc,
          child: const LeadFormPage(
            actor: LeadActor(userId: 'rep-1', isManager: false),
          ),
        ),
      ),
    );
  }

  testWidgets('shows validation errors for empty and invalid fields', (
    tester,
  ) async {
    await pumpForm(tester);
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.text('Name is required'), findsOneWidget);
    expect(find.text('Company is required'), findsOneWidget);
    expect(find.text('Phone is required'), findsOneWidget);
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('rejects a non-Indian mobile number', (tester) async {
    await pumpForm(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Ada');
    await tester.enterText(find.byType(TextFormField).at(1), 'Tyrios');
    await tester.enterText(find.byType(TextFormField).at(2), '12345');
    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.text('Enter a valid Indian mobile number'), findsOneWidget);
    verifyNever(() => bloc.add(any()));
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
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<LeadFormBloc>.value(
          value: bloc,
          child: const LeadFormPage(
            actor: LeadActor(userId: 'manager-1', isManager: true),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(DropdownButtonFormField<LeadStatus>));
    await tester.pumpAndSettle();

    expect(find.text('Won'), findsOneWidget);
    expect(find.text('Lost'), findsOneWidget);
  });

  testWidgets('submits a valid form through the bloc', (tester) async {
    await pumpForm(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Ada');
    await tester.enterText(find.byType(TextFormField).at(1), 'Tyrios');
    await tester.enterText(find.byType(TextFormField).at(2), '9876543210');
    await tester.tap(find.text('Save'));
    await tester.pump();

    verify(
      () => bloc.add(
        const LeadFormSubmitted(
          name: 'Ada',
          company: 'Tyrios',
          phone: '9876543210',
          status: LeadStatus.newLead,
        ),
      ),
    ).called(1);
  });
}
