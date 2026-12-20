import 'package:core_common/core_common.dart';

import '../repositories/lead_repository.dart';

class GetLeadsParams {
  const GetLeadsParams({required this.page, this.query = ''});

  final int page;
  final String query;
}

class GetLeadsUseCase implements UseCase<LeadPage, GetLeadsParams> {
  const GetLeadsUseCase(this._repository);

  final LeadRepository _repository;

  @override
  Future<LeadPage> call(GetLeadsParams params) {
    return _repository.getLeads(page: params.page, query: params.query);
  }
}
