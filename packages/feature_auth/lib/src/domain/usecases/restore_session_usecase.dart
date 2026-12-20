import 'package:core_common/core_common.dart';

import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

class RestoreSessionUseCase {
  const RestoreSessionUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthSession?>> call(NoParams params) {
    return _repository.restoreSession();
  }
}
