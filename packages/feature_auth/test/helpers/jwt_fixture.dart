import 'dart:convert';

String encodeJwt({
  String userId = 'rep-1',
  String email = 'rep1@tyrios.test',
  String role = 'rep',
  required int exp,
}) {
  String encodePart(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

  return '${encodePart({'alg': 'none', 'typ': 'JWT'})}.'
      '${encodePart({'sub': userId, 'email': email, 'role': role, 'exp': exp})}.sig';
}
