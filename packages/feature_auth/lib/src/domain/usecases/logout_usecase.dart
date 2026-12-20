import 'package:core_common/core_common.dart';

import '../repositories/auth_repository.dart';

class LogoutUseCase {
  const LogoutUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call(NoParams params) => _repository.logout();
}
