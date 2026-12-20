import 'package:core_common/core_common.dart';

import '../entities/auth_session.dart';
import '../repositories/auth_repository.dart';

class LoginParams {
  const LoginParams({required this.email, required this.password});

  final String email;
  final String password;
}

class LoginUseCase {
  const LoginUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthSession>> call(LoginParams params) {
    final email = params.email.trim();
    final password = params.password;
    if (email.isEmpty || password.isEmpty) {
      return Future.value(
        const FailureResult(
          ValidationFailure('Email and password are required'),
        ),
      );
    }
    return _repository.login(email: email, password: password);
  }
}
