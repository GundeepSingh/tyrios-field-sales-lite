import 'dart:convert';

/// Decodes a JWT payload without verifying the signature.
/// Signature checks belong on the server. The client only reads claims.
class JwtPayload {
  const JwtPayload._(this.claims);

  factory JwtPayload.parse(String token) {
    final parts = token.split('.');
    if (parts.length != 3) {
      return const JwtPayload._({});
    }

    try {
      final normalized = base64Url.normalize(parts[1]);
      final decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)));
      if (decoded is Map<String, dynamic>) {
        return JwtPayload._(decoded);
      }
    } on FormatException {
      return const JwtPayload._({});
    }

    return const JwtPayload._({});
  }

  final Map<String, dynamic> claims;

  String? get subject => claims['sub'] as String?;

  String? get email => claims['email'] as String?;

  String? get role => claims['role'] as String?;

  bool isExpired({DateTime Function()? clock}) {
    final exp = claims['exp'];
    final expiresAt = switch (exp) {
      final int value => value,
      final num value => value.toInt(),
      _ => null,
    };
    if (expiresAt == null) {
      return true;
    }
    final now =
        (clock ?? DateTime.now)().toUtc().millisecondsSinceEpoch ~/ 1000;
    return now >= expiresAt;
  }
}
