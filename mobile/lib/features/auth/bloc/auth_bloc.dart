import 'package:bonkuin/data/repositories/auth_repository.dart';
import 'package:bonkuin/features/auth/bloc/auth_event.dart';
import 'package:bonkuin/features/auth/bloc/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this.authRepository}) : super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthSessionExpired>(_onSessionExpired);
  }

  final AuthRepository authRepository;
  bool _loggingOut = false;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    try {
      final user = await authRepository.currentUser();
      if (user != null) {
        emit(AuthAuthenticated(user));
      } else {
        emit(const AuthUnauthenticated());
      }
    } catch (error) {
      emit(AuthUnauthenticated(errorMessage: error.toString()));
    }
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (_loggingOut) return;
    emit(const AuthLoading());
    try {
      final user = await authRepository.login(
        email: event.email,
        password: event.password,
      );
      emit(AuthAuthenticated(user));
    } catch (error) {
      emit(AuthUnauthenticated(errorMessage: error.toString()));
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (_loggingOut) return;
    _loggingOut = true;
    final current = state;
    if (current is AuthAuthenticated && current.errorMessage != null) {
      emit(AuthAuthenticated(current.user));
    }
    try {
      await authRepository.logout();
      if (!emit.isDone) emit(const AuthUnauthenticated());
    } catch (_) {
      final current = state;
      if (!emit.isDone && current is AuthAuthenticated) {
        emit(
          AuthAuthenticated(
            current.user,
            errorMessage:
                'Belum berhasil keluar. Periksa koneksi lalu coba lagi.',
          ),
        );
      }
    } finally {
      _loggingOut = false;
    }
  }

  Future<void> _onSessionExpired(
    AuthSessionExpired event,
    Emitter<AuthState> emit,
  ) async {
    // The API client already cleared local credentials on 401. Do not call
    // remote logout here, which would issue another unauthorized request.
    emit(
      const AuthUnauthenticated(
        errorMessage: 'Sesi login telah berakhir. Silakan masuk kembali.',
      ),
    );
  }
}
