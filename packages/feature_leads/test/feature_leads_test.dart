import 'package:feature_leads/feature_leads.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exports the leads module', () {
    expect(registerLeadsModule, isNotNull);
  });
}
