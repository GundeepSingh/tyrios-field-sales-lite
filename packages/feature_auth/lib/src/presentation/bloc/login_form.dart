import 'package:equatable/equatable.dart';

/// Login credentials owned by [AuthBloc].
class LoginForm extends Equatable {
  const LoginForm({this.email = '', this.password = ''});

  final String email;
  final String password;

  LoginForm copyWith({String? email, String? password}) {
    return LoginForm(
      email: email ?? this.email,
      password: password ?? this.password,
    );
  }

  @override
  List<Object?> get props => [email, password];
}
