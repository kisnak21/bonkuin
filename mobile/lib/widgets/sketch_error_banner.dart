import 'package:bonkuin/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shared inline error banner with optional retry and dismiss controls.
class SketchErrorBanner extends StatelessWidget {
  const SketchErrorBanner({
    super.key,
    required this.message,
    this.onRetry,
    this.onDismiss,
  });

  final String message;
  final VoidCallback? onRetry;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.expenseSoft,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.expenseText),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline,
            color: AppColors.expenseBannerText,
            size: 18,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.ui(
                size: 13,
                weight: FontWeight.w600,
                color: AppColors.expenseBannerText,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: Text(
                'Coba Lagi',
                style: AppTypography.ui(
                  size: 12,
                  weight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
          if (onDismiss != null)
            IconButton(
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTouchTarget,
                minHeight: AppSpacing.minTouchTarget,
              ),
              tooltip: 'Tutup pesan',
              onPressed: onDismiss,
              icon: const Icon(Icons.close, size: 18, color: AppColors.ink),
            ),
        ],
      ),
    );
  }
}
