import 'package:bonkuin/data/models/user_model.dart';

abstract interface class AuthRepository {
  Future<UserModel?> currentUser();
  Future<UserModel> login({required String email, required String password});
  Future<void> logout();
}
