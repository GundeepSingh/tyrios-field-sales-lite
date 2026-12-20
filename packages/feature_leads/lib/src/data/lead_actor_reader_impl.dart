import 'package:core_common/core_common.dart';

import '../domain/lead_actor.dart';
import '../domain/lead_actor_reader.dart';

/// Resolves role from the stored access token, not from UI state.
///
/// Access-token expiry is not treated as signed out. Local writes stay
/// available while a session exists; Dio refreshes the token on the next
/// protected request.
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
    if (userId == null) {
      return null;
    }

    return LeadActor(userId: userId, isManager: payload.role == 'manager');
  }
}
