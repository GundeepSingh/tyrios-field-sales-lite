import 'package:feature_leads/src/domain/lead_actor.dart';
import 'package:feature_leads/src/domain/lead_actor_reader.dart';

class FakeLeadActorReader implements LeadActorReader {
  FakeLeadActorReader({this.actor});

  LeadActor? actor;

  @override
  Future<LeadActor?> currentActor() async => actor;
}
