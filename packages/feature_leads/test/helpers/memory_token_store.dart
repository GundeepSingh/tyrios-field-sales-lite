import 'dart:convert';

import 'package:core_common/core_common.dart';

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore({this.accessToken});

  String? accessToken;
  String? refreshToken;

  @override
  Future<void> clear() async {
    accessToken = null;
    refreshToken = null;
  }

  @override
  Future<String?> readAccessToken() async => accessToken;

  @override
  Future<String?> readRefreshToken() async => refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }
}

String encodeJwt({
  required String userId,
  required String role,
  int exp = 4102444800,
}) {
  String encodePart(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');

  return '${encodePart({'alg': 'none', 'typ': 'JWT'})}.'
      '${encodePart({'sub': userId, 'role': role, 'exp': exp})}.sig';
}
