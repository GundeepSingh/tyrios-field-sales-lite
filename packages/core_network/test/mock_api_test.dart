import 'dart:math';

import 'package:core_network/core_network.dart';
import 'package:test/test.dart';

void main() {
  late DateTime now;
  late MockApi api;

  setUp(() {
    now = DateTime.utc(2026, 1, 1, 12);
    api = MockApi(random: Random(1), clock: () => now, failureRate: 0);
  });

  Map<String, dynamic> login(String email) {
    return api
        .handle(
          method: 'POST',
          path: '/auth/token',
          body: {'email': email, 'password': 'Pass@123'},
        )
        .body;
  }

  String bearer(String email) => 'Bearer ${login(email)['accessToken']}';

  test('seeds 30 leads across two reps', () {
    expect(api.store.leadsById, hasLength(30));
    expect(
      api.store.leadsById.values.where((lead) => lead.assignedTo == 'rep-1'),
      hasLength(15),
    );
    expect(
      api.store.leadsById.values.where((lead) => lead.assignedTo == 'rep-2'),
      hasLength(15),
    );
  });

  test('issues tokens for seeded accounts', () {
    final response = api.handle(
      method: 'POST',
      path: '/auth/token',
      body: {'email': 'manager@tyrios.test', 'password': 'Pass@123'},
    );

    expect(response.statusCode, 200);
    expect(response.body['accessToken'], isNotEmpty);
    expect(response.body['refreshToken'], isNotEmpty);
  });

  test('rejects expired access tokens after 60 seconds', () {
    final auth = bearer('rep1@tyrios.test');
    now = now.add(const Duration(seconds: 60));

    final response = api.handle(
      method: 'GET',
      path: '/leads',
      authorization: auth,
    );

    expect(response.statusCode, 401);
  });

  test('refreshes tokens and rotates the refresh token', () {
    final tokens = login('rep1@tyrios.test');
    final refreshed = api.handle(
      method: 'POST',
      path: '/auth/refresh',
      body: {'refreshToken': tokens['refreshToken']},
    );

    expect(refreshed.statusCode, 200);
    expect(refreshed.body['accessToken'], isNot(tokens['accessToken']));

    final reused = api.handle(
      method: 'POST',
      path: '/auth/refresh',
      body: {'refreshToken': tokens['refreshToken']},
    );
    expect(reused.statusCode, 401);
  });

  test('refreshes after the access token expires and before refresh TTL', () {
    final tokens = login('rep1@tyrios.test');
    now = now.add(const Duration(seconds: 60));

    final refreshed = api.handle(
      method: 'POST',
      path: '/auth/refresh',
      body: {'refreshToken': tokens['refreshToken']},
    );

    expect(refreshed.statusCode, 200);
    expect(refreshed.body['refreshToken'], isNot(tokens['refreshToken']));
  });

  test('rejects expired refresh tokens after 3 minutes', () {
    final tokens = login('rep1@tyrios.test');
    now = now.add(const Duration(minutes: 3));

    final refreshed = api.handle(
      method: 'POST',
      path: '/auth/refresh',
      body: {'refreshToken': tokens['refreshToken']},
    );

    expect(refreshed.statusCode, 401);
    expect(refreshed.body['message'], 'Invalid refresh token');
    expect(
      api.store.refreshTokens.containsKey(tokens['refreshToken']),
      isFalse,
    );
  });

  test('filters leads by role and paginates 20 per page', () {
    final repPage = api.handle(
      method: 'GET',
      path: '/leads',
      query: {'page': 1},
      authorization: bearer('rep1@tyrios.test'),
    );
    final managerPage = api.handle(
      method: 'GET',
      path: '/leads',
      query: {'page': 1},
      authorization: bearer('manager@tyrios.test'),
    );

    expect(repPage.body['total'], 15);
    expect((repPage.body['items'] as List).length, 15);
    expect(managerPage.body['total'], 30);
    expect((managerPage.body['items'] as List).length, 20);

    final managerPage2 = api.handle(
      method: 'GET',
      path: '/leads',
      query: {'page': 2},
      authorization: bearer('manager@tyrios.test'),
    );
    expect((managerPage2.body['items'] as List).length, 10);
  });

  test('searches leads by name', () {
    final response = api.handle(
      method: 'GET',
      path: '/leads',
      query: {'page': 1, 'q': 'Lead 1'},
      authorization: bearer('manager@tyrios.test'),
    );

    final names = (response.body['items'] as List)
        .cast<Map<String, dynamic>>()
        .map((item) => item['name'] as String);
    expect(names, everyElement(contains('Lead 1')));
  });

  test('returns the existing lead when the client repeats an id', () {
    final auth = bearer('rep1@tyrios.test');
    final created = api.handle(
      method: 'POST',
      path: '/leads',
      authorization: auth,
      body: {
        'id': 'client-uuid-1',
        'name': 'Offline Lead',
        'company': 'Acme',
        'phone': '9876543210',
        'status': 'new',
      },
    );
    final repeated = api.handle(
      method: 'POST',
      path: '/leads',
      authorization: auth,
      body: {
        'id': 'client-uuid-1',
        'name': 'Changed',
        'company': 'Acme',
        'phone': '9876543210',
        'status': 'new',
      },
    );

    expect(created.statusCode, 201);
    expect(repeated.statusCode, 200);
    expect(repeated.body['name'], 'Offline Lead');
  });

  test('deletes a lead and treats a repeated delete as success', () {
    final auth = bearer('rep1@tyrios.test');
    final deleted = api.handle(
      method: 'DELETE',
      path: '/leads/lead-1',
      authorization: auth,
    );
    final repeated = api.handle(
      method: 'DELETE',
      path: '/leads/lead-1',
      authorization: auth,
    );

    expect(deleted.statusCode, 204);
    expect(repeated.statusCode, 204);
    expect(api.store.leadsById.containsKey('lead-1'), isFalse);
  });

  test('returns 409 when the lead version is stale', () {
    final auth = bearer('rep1@tyrios.test');
    final conflict = api.handle(
      method: 'PATCH',
      path: '/leads/lead-1',
      authorization: auth,
      body: {'version': 99, 'name': 'Updated'},
    );

    expect(conflict.statusCode, 409);
  });

  test('blocks reps from marking a lead won or lost', () {
    final response = api.handle(
      method: 'PATCH',
      path: '/leads/lead-1',
      authorization: bearer('rep1@tyrios.test'),
      body: {'version': 1, 'status': 'won'},
    );

    expect(response.statusCode, 403);
    expect(
      response.body['message'],
      'Only managers are allowed to set status won/lost. Please login as a manager',
    );
  });

  test('lets a rep edit other fields on a lead that is already lost', () {
    final existing = api.store.leadsById['lead-29']!;
    expect(existing.status, 'lost');
    expect(existing.assignedTo, 'rep-1');

    final response = api.handle(
      method: 'PATCH',
      path: '/leads/lead-29',
      authorization: bearer('rep1@tyrios.test'),
      body: {
        'version': existing.version,
        'name': existing.name,
        'company': existing.company,
        'phone': '9876543022',
        'status': 'lost',
      },
    );

    expect(response.statusCode, 200);
    expect(response.body['phone'], '9876543022');
    expect(response.body['status'], 'lost');
  });

  test('returns 500 when the failure roll succeeds', () {
    final failingApi = MockApi(random: _AlwaysFailRandom());

    final response = failingApi.handle(
      method: 'POST',
      path: '/auth/token',
      body: {'email': 'rep1@tyrios.test', 'password': 'Pass@123'},
    );

    expect(response.statusCode, 500);
  });
}

class _AlwaysFailRandom implements Random {
  @override
  bool nextBool() => true;

  @override
  double nextDouble() => 0;

  @override
  int nextInt(int max) => 0;
}
