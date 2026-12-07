import '../../../core/api/api_client.dart';
import '../models/auth_models.dart';
import '../../../shared/models/user.dart';

class AuthRepository {
  const AuthRepository(this._api);

  final ApiClient _api;

  /// [identifier] boleh berupa username atau email.
  Future<LoginResult> login(String identifier, String password) async {
    final response = await _api.post(
      '/login',
      data: {'username': identifier, 'password': password},
    );
    return LoginResult.fromJson(response);
  }

  Future<User> me() async {
    final response = await _api.get('/me');
    return User.fromJson(response['data'] as Map<String, dynamic>? ?? {});
  }

  Future<void> logout() async {
    await _api.post('/logout');
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _api.put(
      '/me/password',
      data: {
        'current_password': currentPassword,
        'new_password': newPassword,
        'new_password_confirmation': newPassword,
      },
    );
  }
}
