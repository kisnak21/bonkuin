import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:material_ui/material_ui.dart';

/// Primary CTA button styled with Style 1B ink border and hard-edge offset.
class SketchPrimaryButton extends StatelessWidget {
  const SketchPrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.semanticLabel,
    this.leading,
  });

  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final String? semanticLabel;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return SketchPressable(
      enabled: enabled,
      semanticLabel: semanticLabel ?? label,
      onTap: onTap,
      builder: (context, isPressed) => SketchSurface(
        backgroundColor: !enabled
            ? AppColors.surfaceMuted
            : (isPressed ? AppColors.accentPressed : AppColors.accent),
        borderColor: enabled ? AppColors.ink : AppColors.borderSubtle,
        offsetColor: enabled ? AppColors.ink : AppColors.borderSubtle,
        showOffset: enabled,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + 2,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 22),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: AppSpacing.xs + 2),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(
                    size: 15,
                    weight: FontWeight.w700,
                    color: enabled ? AppColors.ink : AppColors.inkMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
