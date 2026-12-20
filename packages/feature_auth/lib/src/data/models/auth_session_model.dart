import 'package:core_common/core_common.dart';

import '../../domain/entities/auth_session.dart';

class AuthSessionModel {
  const AuthSessionModel({
    required this.userId,
    required this.email,
    required this.role,
    required this.accessToken,
    required this.refreshToken,
  });

  factory AuthSessionModel.fromTokens({
    required String accessToken,
    required String refreshToken,
  }) {
    final payload = JwtPayload.parse(accessToken);
    return AuthSessionModel(
      userId: payload.subject ?? '',
      email: payload.email ?? '',
      role: payload.role ?? 'rep',
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  final String userId;
  final String email;
  final String role;
  final String accessToken;
  final String refreshToken;

  AuthSession toEntity() {
    return AuthSession(
      userId: userId,
      email: email,
      role: role,
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }
}
