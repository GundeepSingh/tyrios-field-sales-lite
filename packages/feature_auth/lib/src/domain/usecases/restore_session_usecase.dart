import 'package:core_common/core_common.dart';

import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

class RestoreSessionUseCase implements UseCase<AuthSession?, NoParams> {
  const RestoreSessionUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<AuthSession?> call(NoParams params) => _repository.restoreSession();
}
