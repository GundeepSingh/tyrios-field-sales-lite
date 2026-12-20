import 'lead_actor.dart';

/// Reads the signed-in actor. The data layer owns the session source.
abstract class LeadActorReader {
  Future<LeadActor?> currentActor();
}
