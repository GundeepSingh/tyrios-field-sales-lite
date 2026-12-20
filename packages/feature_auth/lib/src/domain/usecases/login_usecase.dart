import 'package:core_common/core_common.dart';

import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

class LoginParams {
  const LoginParams({required this.email, required this.password});

  final String email;
  final String password;
}

class LoginUseCase implements UseCase<AuthSession, LoginParams> {
  const LoginUseCase(this._repository);

  final AuthRepository _repository;

  @override
  Future<AuthSession> call(LoginParams params) {
    return _repository.login(email: params.email, password: params.password);
  }
}
