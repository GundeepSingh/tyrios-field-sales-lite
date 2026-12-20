import 'package:equatable/equatable.dart';

class AuthSession extends Equatable {
  const AuthSession({
    required this.userId,
    required this.email,
    required this.role,
    required this.accessToken,
    required this.refreshToken,
  });

  final String userId;
  final String email;
  final String role;
  final String accessToken;
  final String refreshToken;

  bool get isManager => role == 'manager';

  @override
  List<Object?> get props => [userId, email, role, accessToken, refreshToken];
}
