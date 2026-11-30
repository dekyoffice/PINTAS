import '../../../shared/models/user.dart';

class LoginResult {
  const LoginResult({required this.token, required this.user});

  final String token;
  final User user;

  factory LoginResult.fromJson(Map<String, dynamic> json) {
    return LoginResult(
      token: json['token']?.toString() ?? '',
      user: User.fromJson(json['user'] as Map<String, dynamic>? ?? {}),
    );
  }
}
