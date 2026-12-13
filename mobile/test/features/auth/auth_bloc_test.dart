import 'package:bloc_test/bloc_test.dart';
import 'package:bonkuin/data/models/user_model.dart';
import 'package:bonkuin/data/repositories/auth_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_auth_repository.dart';
import 'package:bonkuin/features/auth/bloc/auth_bloc.dart';
import 'package:bonkuin/features/auth/bloc/auth_event.dart';
import 'package:bonkuin/features/auth/bloc/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _ThrowingAuthRepository implements AuthRepository {
  @override
  Future<UserModel?> currentUser() async {
    throw Exception('Gagal membaca sesi lokal.');
  }

  @override
  Future<UserModel> login({required String email, required String password}) {
    throw UnimplementedError();
  }

  @override
  Future<void> logout() async {
    throw Exception('Gagal menghapus sesi.');
  }
}

void main() {
  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'emits AuthUnauthenticated when started without active session',
      build: () => AuthBloc(
        authRepository: FakeAuthRepository(delay: Duration.zero),
      ),
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [const AuthUnauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthLoading then AuthAuthenticated on valid login',
      build: () => AuthBloc(
        authRepository: FakeAuthRepository(delay: Duration.zero),
      ),
      act: (bloc) => bloc.add(
        const AuthLoginRequested(
          email: 'kresna@bonkuin.id',
          password: 'password123',
        ),
      ),
      expect: () => [
        const AuthLoading(),
        const AuthAuthenticated(
          UserModel(id: 1, name: 'Kresna', email: 'kresna@bonkuin.id'),
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthUnauthenticated with errorMessage when login fails',
      build: () => AuthBloc(
        authRepository: FakeAuthRepository(delay: Duration.zero),
      ),
      act: (bloc) => bloc.add(
        const AuthLoginRequested(email: 'bad', password: '12'),
      ),
      expect: () => [
        const AuthLoading(),
        const AuthUnauthenticated(errorMessage: 'Format email belum valid.'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthUnauthenticated on logout',
      build: () => AuthBloc(
        authRepository: FakeAuthRepository(
          delay: Duration.zero,
          initialUser: const UserModel(
            id: 1,
            name: 'Kresna',
            email: 'kresna@bonkuin.id',
          ),
        ),
      ),
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      expect: () => [const AuthUnauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthUnauthenticated with errorMessage when currentUser throws',
      build: () => AuthBloc(authRepository: _ThrowingAuthRepository()),
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => [
        const AuthUnauthenticated(
          errorMessage: 'Exception: Gagal membaca sesi lokal.',
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthUnauthenticated with errorMessage when logout throws',
      build: () => AuthBloc(authRepository: _ThrowingAuthRepository()),
      act: (bloc) => bloc.add(const AuthLogoutRequested()),
      expect: () => [
        const AuthUnauthenticated(
          errorMessage: 'Exception: Gagal menghapus sesi.',
        ),
      ],
    );
  });
}
