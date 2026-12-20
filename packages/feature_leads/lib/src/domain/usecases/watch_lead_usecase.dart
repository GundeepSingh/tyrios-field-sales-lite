import '../entities/lead.dart';
import '../repositories/lead_repository.dart';

class WatchLeadUseCase {
  const WatchLeadUseCase(this._repository);

  final LeadRepository _repository;

  Stream<Lead?> call(String id) {
    return _repository.watchLeads().map((leads) {
      for (final lead in leads) {
        if (lead.id == id) {
          return lead;
        }
      }
      return null;
    });
  }
}
