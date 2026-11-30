import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  TokenStorage(this._storage);

  static const _tokenKey = 'auth_token';

  final FlutterSecureStorage _storage;

  Future<String?> readToken() async => _storage.read(key: _tokenKey);

  Future<void> saveToken(String token) async =>
      _storage.write(key: _tokenKey, value: token);

  Future<void> clear() async => _storage.delete(key: _tokenKey);
}
