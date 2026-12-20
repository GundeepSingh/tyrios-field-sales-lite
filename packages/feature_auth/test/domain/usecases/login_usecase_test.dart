import 'package:core_common/core_common.dart';
import 'package:feature_auth/src/domain/entities/auth_session.dart';
import 'package:feature_auth/src/domain/repositories/auth_repository.dart';
import 'package:feature_auth/src/domain/usecases/login_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;
  late LoginUseCase useCase;

  const session = AuthSession(
    userId: 'rep-1',
    email: 'rep1@tyrios.test',
    role: 'rep',
    accessToken: 'access',
    refreshToken: 'refresh',
  );

  setUp(() {
    repository = MockAuthRepository();
    useCase = LoginUseCase(repository);
  });

  test('rejects empty credentials without calling the repository', () async {
    final result = await useCase(const LoginParams(email: '  ', password: ''));

    expect(result, isA<FailureResult<AuthSession>>());
    expect(
      result.fold(onFailure: (failure) => failure, onSuccess: (_) => null),
      isA<ValidationFailure>(),
    );
    verifyNever(
      () => repository.login(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    );
  });

  test('trims the email and returns the repository session', () async {
    when(
      () => repository.login(email: 'rep1@tyrios.test', password: 'Pass@123'),
    ).thenAnswer((_) async => const Success(session));

    final result = await useCase(
      const LoginParams(email: '  rep1@tyrios.test  ', password: 'Pass@123'),
    );

    expect(
      result.fold(onFailure: (_) => null, onSuccess: (value) => value),
      session,
    );
  });
}
