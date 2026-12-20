import 'dart:convert';

import 'package:core_common/core_common.dart';
import 'package:test/test.dart';

String encodeJwt(Map<String, Object> payload) {
  String encodePart(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

  return '${encodePart({'alg': 'none', 'typ': 'JWT'})}.'
      '${encodePart(payload)}.sig';
}

void main() {
  test('reads identity claims from a JWT payload', () {
    final token = encodeJwt({
      'sub': 'rep-1',
      'email': 'rep1@tyrios.test',
      'role': 'rep',
      'exp': 2_000_000_000,
    });

    final payload = JwtPayload.parse(token);

    expect(payload.subject, 'rep-1');
    expect(payload.email, 'rep1@tyrios.test');
    expect(payload.role, 'rep');
    expect(payload.isExpired(clock: () => DateTime.utc(2026)), isFalse);
  });

  test('treats a missing or elapsed exp claim as expired', () {
    final expired = JwtPayload.parse(
      encodeJwt({'sub': 'rep-1', 'exp': 1_700_000_000}),
    );
    final malformed = JwtPayload.parse('not-a-jwt');

    expect(expired.isExpired(clock: () => DateTime.utc(2026)), isTrue);
    expect(malformed.isExpired(), isTrue);
  });
}
