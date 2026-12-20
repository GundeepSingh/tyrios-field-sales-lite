import 'package:feature_leads/src/data/lead_actor_reader_impl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/memory_token_store.dart';

void main() {
  test('reads manager role from the stored access token', () async {
    final store = MemoryTokenStore(
      accessToken: encodeJwt(userId: 'manager-1', role: 'manager'),
    );
    final reader = TokenLeadActorReader(store);

    final actor = await reader.currentActor();

    expect(actor?.userId, 'manager-1');
    expect(actor?.isManager, isTrue);
  });

  test('treats a missing token as signed out', () async {
    final reader = TokenLeadActorReader(MemoryTokenStore());

    expect(await reader.currentActor(), isNull);
  });

  test('reads role from an expired access token', () async {
    final store = MemoryTokenStore(
      accessToken: encodeJwt(userId: 'rep-1', role: 'rep', exp: 1),
    );
    final reader = TokenLeadActorReader(store);

    final actor = await reader.currentActor();

    expect(actor?.userId, 'rep-1');
    expect(actor?.isManager, isFalse);
  });
}
