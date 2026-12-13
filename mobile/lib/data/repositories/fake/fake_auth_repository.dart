import 'package:bonkuin/data/models/user_model.dart';
import 'package:bonkuin/data/repositories/auth_repository.dart';

class FakeAuthException implements Exception {
  const FakeAuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.delay = const Duration(milliseconds: 220),
    UserModel? initialUser,
  }) : _currentUser = initialUser;

  final Duration delay;
  UserModel? _currentUser;

  static const String demoEmail = 'kresna@bonkuin.id';
  static const String demoPassword = 'password123';

  @override
  Future<UserModel?> currentUser() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return _currentUser;
  }

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final normalizedEmail = email.trim().toLowerCase();
    if (!normalizedEmail.contains('@') || !normalizedEmail.contains('.')) {
      throw const FakeAuthException('Format email belum valid.');
    }
    if (password.length < 4) {
      throw const FakeAuthException('Kata sandi minimal 4 karakter.');
    }

    final namePart = normalizedEmail.split('@').first;
    final displayName = namePart.isEmpty
        ? 'Kresna'
        : '${namePart[0].toUpperCase()}${namePart.substring(1)}';
    final user = UserModel(id: 1, name: displayName, email: normalizedEmail);
    _currentUser = user;
    return user;
  }

  @override
  Future<void> logout() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    _currentUser = null;
  }
}
