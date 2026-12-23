import 'package:bonkuin/data/models/user_model.dart';
import 'package:bonkuin/data/network/api_exception.dart';
import 'package:bonkuin/data/network/bonkuin_api_client.dart';
import 'package:bonkuin/data/repositories/auth_repository.dart';
import 'package:bonkuin/data/storage/session_storage.dart';

/// Production [AuthRepository] backed by Vercel `/api/login` and [SessionStorage].
class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository({
    required this._apiClient,
    required this._sessionStorage,
  });

  final BonkuinApiClient _apiClient;
  final SessionStorage _sessionStorage;

  @override
  Future<UserModel?> currentUser() async {
    final token = await _sessionStorage.readToken();
    final user = await _sessionStorage.readUser();
    if (token == null || token.isEmpty || user == null) {
      if (token != null || user != null) {
        await _sessionStorage.clear();
      }
      return null;
    }
    return user;
  }

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.postJson(
      '/api/login',
      body: {'email': email.trim(), 'password': password},
      authenticated: false,
    );

    final token = response['token'];
    final userJson = response['user'];
    if (token is! String ||
        token.isEmpty ||
        userJson is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Format respons login server tidak valid.',
      );
    }

    final user = UserModel.fromJson(userJson);
    await _sessionStorage.writeToken(token);
    await _sessionStorage.writeUser(user);
    return user;
  }

  @override
  Future<void> logout() async {
    final token = await _sessionStorage.readToken();
    if (token != null) {
      try {
        await _apiClient.postJson(
          '/api/logout',
          body: const {},
          invalidateSessionOnUnauthorized: false,
        );
      } on ApiException catch (error) {
        if (error.statusCode != 401) rethrow;
      }
    }
    await _sessionStorage.clear();
  }
}
