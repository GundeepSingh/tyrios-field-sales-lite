import 'package:core_sync/core_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const policy = RetryPolicy();

  test('doubles the delay after each failed attempt', () {
    expect(policy.delayForAttempt(1), const Duration(milliseconds: 400));
    expect(policy.delayForAttempt(2), const Duration(milliseconds: 800));
    expect(policy.delayForAttempt(3), const Duration(milliseconds: 1600));
  });

  test('caps the delay at the configured maximum', () {
    expect(policy.delayForAttempt(20), const Duration(seconds: 30));
  });
}
