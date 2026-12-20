import 'package:bloc_test/bloc_test.dart';
import 'package:feature_leads/feature_leads.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLeadListBloc extends MockBloc<LeadListEvent, LeadListState>
    implements LeadListBloc {}

void main() {
  late MockLeadListBloc bloc;

  final lead = Lead(
    id: 'lead-1',
    name: 'Ada Lovelace',
    company: 'Tyrios',
    phone: '9999999999',
    status: LeadStatus.qualified,
    assignedTo: 'rep-1',
    version: 1,
    updatedAt: DateTime.utc(2026, 4),
  );

  setUpAll(() {
    registerFallbackValue(const LeadListStarted());
  });

  setUp(() {
    bloc = MockLeadListBloc();
  });

  Future<void> pumpPage(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<LeadListBloc>.value(
          value: bloc,
          child: LeadListPage(
            actor: const LeadActor(userId: 'rep-1', isManager: false),
            onLogout: () {},
          ),
        ),
      ),
    );
  }

  testWidgets('shows a loading indicator', (tester) async {
    when(
      () => bloc.state,
    ).thenReturn(const LeadListState(status: LeadListStatus.loading));

    await pumpPage(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows cached leads from local state', (tester) async {
    when(() => bloc.state).thenReturn(
      LeadListState(
        status: LeadListStatus.success,
        leads: [lead],
        isOffline: true,
      ),
    );

    await pumpPage(tester);

    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('Search leads by name'), findsOneWidget);
  });

  testWidgets('shows the empty state', (tester) async {
    when(
      () => bloc.state,
    ).thenReturn(const LeadListState(status: LeadListStatus.empty));

    await pumpPage(tester);

    expect(find.text('No leads yet'), findsOneWidget);
  });

  testWidgets('shows the error state and retries', (tester) async {
    when(() => bloc.state).thenReturn(
      const LeadListState(
        status: LeadListStatus.failure,
        message: 'Unable to load leads',
      ),
    );

    await pumpPage(tester);
    await tester.tap(find.text('Retry'));

    expect(find.text('Unable to load leads'), findsWidgets);
    verify(() => bloc.add(const LeadListRetried())).called(1);
  });
}
