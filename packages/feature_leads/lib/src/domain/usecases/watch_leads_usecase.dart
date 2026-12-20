import '../entities/lead.dart';
import '../repositories/lead_repository.dart';

class WatchLeadsUseCase {
  const WatchLeadsUseCase(this._repository);

  final LeadRepository _repository;

  Stream<List<Lead>> call({String query = ''}) {
    return _repository.watchLeads(query: query);
  }
}
