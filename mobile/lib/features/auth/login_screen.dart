import 'package:bonkuin/data/repositories/fake/fake_auth_repository.dart';
import 'package:bonkuin/features/auth/bloc/auth_bloc.dart';
import 'package:bonkuin/features/auth/bloc/auth_event.dart';
import 'package:bonkuin/features/auth/bloc/auth_state.dart';
import 'package:bonkuin/features/auth/widgets/login_brand_header.dart';
import 'package:bonkuin/features/auth/widgets/login_form.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    context.read<AuthBloc>().add(
      AuthLoginRequested(
        email: _emailController.text,
        password: _passwordController.text,
      ),
    );
  }

  void _fillDemo() {
    if (!kDebugMode) return;
    _emailController.text = FakeAuthRepository.demoEmail;
    _passwordController.text = FakeAuthRepository.demoPassword;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  final errorMessage = state is AuthUnauthenticated
                      ? state.errorMessage
                      : null;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const LoginBrandHeader(),
                      const SizedBox(height: AppSpacing.xl),
                      LoginForm(
                        emailController: _emailController,
                        passwordController: _passwordController,
                        isLoading: state is AuthLoading,
                        serverError: errorMessage,
                        onSubmit: _submit,
                        onFillDemo: kDebugMode ? _fillDemo : null,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
