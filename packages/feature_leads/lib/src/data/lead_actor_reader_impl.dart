import 'package:core_common/core_common.dart';

import '../domain/lead_actor.dart';
import '../domain/lead_actor_reader.dart';

/// Resolves role from the stored access token, not from UI state.
class TokenLeadActorReader implements LeadActorReader {
  const TokenLeadActorReader(this._tokenStore);

  final TokenStore _tokenStore;

  @override
  Future<LeadActor?> currentActor() async {
    final accessToken = await _tokenStore.readAccessToken();
    if (accessToken == null) {
      return null;
    }

    final payload = JwtPayload.parse(accessToken);
    final userId = payload.subject;
    if (userId == null || payload.isExpired()) {
      return null;
    }

    return LeadActor(userId: userId, isManager: payload.role == 'manager');
  }
}
