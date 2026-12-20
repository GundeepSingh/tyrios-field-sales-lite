import 'dart:convert';

/// Unsigned JWT helper for the in-app mock. Not used for real auth.
class MockJwt {
  const MockJwt();

  String encode(Map<String, Object> payload) {
    String encodePart(Object value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

    return '${encodePart({'alg': 'none', 'typ': 'JWT'})}.'
        '${encodePart(payload)}.mock';
  }

  Map<String, dynamic>? decode(String token) {
    final parts = token.split('.');
    if (parts.length != 3) {
      return null;
    }

    try {
      final normalized = base64Url.normalize(parts[1]);
      final decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }
}
