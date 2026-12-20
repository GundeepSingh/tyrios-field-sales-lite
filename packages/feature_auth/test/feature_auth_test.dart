import 'package:feature_auth/feature_auth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exports the auth module and session gate', () {
    expect(registerAuthModule, isNotNull);
    expect(AuthGate, isNotNull);
  });
}
