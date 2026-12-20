import '../entities/lead.dart';
import '../repositories/lead_repository.dart';

class GetLeadUseCase {
  const GetLeadUseCase(this._repository);

  final LeadRepository _repository;

  Future<Lead?> call(String id) => _repository.getById(id);
}
