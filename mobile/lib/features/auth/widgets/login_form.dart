import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_error_banner.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:bonkuin/widgets/sketch_primary_button.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:bonkuin/widgets/sketch_text_field.dart';
import 'package:material_ui/material_ui.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({
    super.key,
    required this.emailController,
    required this.passwordController,
    required this.isLoading,
    required this.onSubmit,
    this.onFillDemo,
    this.serverError,
  });

  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool isLoading;
  final VoidCallback onSubmit;
  final VoidCallback? onFillDemo;
  final String? serverError;

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  bool _obscurePassword = true;
  String? _emailError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    widget.emailController.addListener(_handleEmailChanged);
    widget.passwordController.addListener(_handlePasswordChanged);
  }

  @override
  void didUpdateWidget(covariant LoginForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.emailController != widget.emailController) {
      oldWidget.emailController.removeListener(_handleEmailChanged);
      widget.emailController.addListener(_handleEmailChanged);
    }
    if (oldWidget.passwordController != widget.passwordController) {
      oldWidget.passwordController.removeListener(_handlePasswordChanged);
      widget.passwordController.addListener(_handlePasswordChanged);
    }
  }

  @override
  void dispose() {
    widget.emailController.removeListener(_handleEmailChanged);
    widget.passwordController.removeListener(_handlePasswordChanged);
    super.dispose();
  }

  void _handleEmailChanged() {
    final hasText = widget.emailController.text.trim().isNotEmpty;
    if ((_emailError != null && hasText) || widget.serverError != null) {
      setState(() {
        if (hasText) _emailError = null;
      });
    }
  }

  void _handlePasswordChanged() {
    final hasText = widget.passwordController.text.isNotEmpty;
    if ((_passwordError != null && hasText) || widget.serverError != null) {
      setState(() {
        if (hasText) _passwordError = null;
      });
    }
  }

  void _handleSubmit() {
    final email = widget.emailController.text.trim();
    final password = widget.passwordController.text;
    setState(() {
      _emailError = email.isEmpty ? 'Email wajib diisi.' : null;
      _passwordError = password.isEmpty ? 'Kata sandi wajib diisi.' : null;
    });
    if (_emailError == null && _passwordError == null) {
      widget.onSubmit();
    }
  }

  @override
  Widget build(BuildContext context) {
    final canRetryServerError =
        !widget.isLoading &&
        widget.emailController.text.trim().isNotEmpty &&
        widget.passwordController.text.isNotEmpty;
    return SketchSurface(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.serverError != null) ...[
            SketchErrorBanner(
              message: widget.serverError!,
              onRetry: canRetryServerError ? _handleSubmit : null,
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          SketchTextField(
            label: 'Email',
            controller: widget.emailController,
            hint: 'nama@email.com',
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            errorText: _emailError,
          ),
          const SizedBox(height: AppSpacing.lg),
          SketchTextField(
            label: 'Kata sandi',
            controller: widget.passwordController,
            hint: 'Masukkan kata sandi',
            obscureText: _obscurePassword,
            autofillHints: const [AutofillHints.password],
            errorText: _passwordError,
            suffix: IconButton(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: _obscurePassword
                  ? 'Tampilkan kata sandi'
                  : 'Sembunyikan kata sandi',
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: AppColors.inkMuted,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SketchPrimaryButton(
            label: widget.isLoading ? 'Memeriksa...' : 'Masuk',
            semanticLabel: 'Masuk',
            enabled: !widget.isLoading,
            onTap: _handleSubmit,
          ),
          if (widget.onFillDemo != null) ...[
            const SizedBox(height: AppSpacing.md),
            SketchPressable(
              enabled: !widget.isLoading,
              semanticLabel: 'Isi akun demo',
              onTap: widget.onFillDemo,
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Text(
                  'Isi akun demo',
                  style: AppTypography.ui(size: 13, weight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
