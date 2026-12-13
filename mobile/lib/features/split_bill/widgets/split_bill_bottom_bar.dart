import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/widgets/sketch_error_banner.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:bonkuin/widgets/sketch_primary_button.dart';
import 'package:material_ui/material_ui.dart';

class SplitBillBottomBar extends StatelessWidget {
  const SplitBillBottomBar({
    super.key,
    required this.myName,
    required this.myShareTotal,
    required this.saveMyShare,
    required this.canSubmit,
    required this.isSubmitting,
    required this.onSubmit,
    required this.onBackToHome,
    this.disabledHint,
    this.savedConfirmation,
    this.errorMessage,
    this.onRetry,
  });

  final String myName;
  final int myShareTotal;
  final bool saveMyShare;
  final bool canSubmit;
  final bool isSubmitting;
  final VoidCallback onSubmit;
  final VoidCallback onBackToHome;
  final String? disabledHint;
  final String? savedConfirmation;
  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final ctaLabel = isSubmitting
        ? 'Menyimpan...'
        : (saveMyShare ? 'Simpan Porsiku' : 'Simpan Split Bill');

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.ink, width: AppBorders.inkWidth),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (errorMessage != null) ...[
              SketchErrorBanner(
                message: errorMessage!,
                onRetry: onRetry,
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (savedConfirmation != null) ...[
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.positiveSoft,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: AppColors.positiveText),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      savedConfirmation!,
                      style: AppTypography.ui(
                        size: 13,
                        weight: FontWeight.w700,
                        color: AppColors.positiveText,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SketchPressable(
                      onTap: onBackToHome,
                      semanticLabel: 'Kembali ke Beranda',
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 44),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(color: AppColors.ink),
                        ),
                        child: Text(
                          'Kembali ke Beranda',
                          style: AppTypography.ui(
                            size: 13,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Porsi $myName',
                        style: AppTypography.sketchNote(
                          size: 14,
                          color: AppColors.inkMuted,
                        ),
                      ),
                      Text(
                        RupiahFormatter.format(myShareTotal),
                        style: AppTypography.amountStyle(
                          size: 18,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: SketchPrimaryButton(
                    label: ctaLabel,
                    enabled: canSubmit,
                    onTap: onSubmit,
                  ),
                ),
              ],
            ),
            if (disabledHint != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                disabledHint!,
                style: AppTypography.ui(size: 12, color: AppColors.inkMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
