import 'mock_models.dart';
import 'mock_seed.dart';

/// Process-local API state. Survives for the app session only.
class MockApiStore {
  MockApiStore() {
    reset();
  }

  final Map<String, MockUser> usersByEmail = {};
  final Map<String, MockLead> leadsById = {};
  final Map<String, MockRefreshGrant> refreshTokens = {};

  void reset() {
    usersByEmail
      ..clear()
      ..addEntries(MockSeed.users.map((user) => MapEntry(user.email, user)));
    leadsById
      ..clear()
      ..addEntries(MockSeed.leads().map((lead) => MapEntry(lead.id, lead)));
    refreshTokens.clear();
  }
}
