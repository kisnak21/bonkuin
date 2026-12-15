import 'package:bonkuin/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shared labeled text input styled with Style 1B ink border.
class SketchTextField extends StatelessWidget {
  const SketchTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.obscureText = false,
    this.keyboardType,
    this.autofillHints,
    this.errorText,
    this.suffix,
    this.maxLength,
    this.onChanged,
    this.enabled = true,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool obscureText;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final String? errorText;
  final Widget? suffix;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.ui(size: 13, weight: FontWeight.w600)),
        const SizedBox(height: AppSpacing.xs + 2),
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: errorText != null ? AppColors.expenseText : AppColors.ink,
              width: AppBorders.inkWidth,
            ),
          ),
          child: TextField(
            enabled: enabled,
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            autofillHints: autofillHints,
            maxLength: maxLength,
            onChanged: onChanged,
            style: AppTypography.ui(size: 15),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppTypography.ui(size: 14, color: AppColors.inkMuted),
              counterText: '',
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md + 2,
              ),
              suffixIcon: suffix,
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            errorText!,
            style: AppTypography.ui(
              size: 12,
              weight: FontWeight.w600,
              color: AppColors.expenseText,
            ),
          ),
        ],
      ],
    );
  }
}
