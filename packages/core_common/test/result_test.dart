import 'package:core_common/core_common.dart';
import 'package:test/test.dart';

void main() {
  test('folds a success value', () {
    const result = Success<int>(7);

    final value = result.fold(onFailure: (_) => -1, onSuccess: (data) => data);

    expect(result.isSuccess, isTrue);
    expect(value, 7);
  });

  test('folds a typed failure', () {
    const result = FailureResult<int>(AuthFailure('Invalid credentials'));

    final message = result.fold(
      onFailure: (failure) => failure.message,
      onSuccess: (_) => 'ok',
    );

    expect(result.isSuccess, isFalse);
    expect(message, 'Invalid credentials');
  });
}
