import 'dart:convert';

import 'package:bonkuin/data/models/user_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persistent storage boundary for Bearer token and authenticated user metadata.
abstract interface class SessionStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<UserModel?> readUser();
  Future<void> writeUser(UserModel user);
  Future<void> clear();
}

/// Secure keystore/keychain-backed implementation using [FlutterSecureStorage].
class SecureSessionStorage implements SessionStorage {
  const SecureSessionStorage({
    this._storage = const FlutterSecureStorage(),
  });

  static const String _tokenKey = 'bonkuin_api_token';
  static const String _userKey = 'bonkuin_auth_user';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      if (token == null || token.trim().isEmpty) {
        return null;
      }
      return token.trim();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeToken(String token) {
    return _storage.write(key: _tokenKey, value: token);
  }

  @override
  Future<UserModel?> readUser() async {
    try {
      final raw = await _storage.read(key: _userKey);
      if (raw == null || raw.trim().isEmpty) {
        return null;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        await clear();
        return null;
      }
      return UserModel.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeUser(UserModel user) {
    return _storage.write(key: _userKey, value: jsonEncode(user.toJson()));
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
  }
}
