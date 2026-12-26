import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:bonkuin/widgets/sketch_receipt_mark.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:material_ui/material_ui.dart';

class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    super.key,
    required this.selectedMonth,
    required this.onPreviousMonth,
    required this.onNextMonth,
    this.onLogout,
    this.lockAction = false,
  });

  final String selectedMonth;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback? onLogout;
  final bool lockAction;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SketchReceiptMark(size: 24),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'bonkuin',
              style: AppTypography.sketchNote(size: 24, color: AppColors.ink),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SketchSurface(
                borderRadius: AppRadius.sm,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _MonthStepButton(
                      icon: Icons.chevron_left,
                      label: 'Bulan sebelumnya',
                      onTap: onPreviousMonth,
                    ),
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                        ),
                        child: Text(
                          RupiahFormatter.formatMonthLabel(selectedMonth),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui(
                            size: 13,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    _MonthStepButton(
                      icon: Icons.chevron_right,
                      label: 'Bulan berikutnya',
                      onTap: onNextMonth,
                    ),
                  ],
                ),
              ),
            ),
            if (onLogout != null) ...[
              const SizedBox(width: AppSpacing.xs),
              Semantics(
                button: true,
                label: lockAction ? 'Kunci aplikasi' : 'Keluar',
                child: IconButton(
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.minTouchTarget,
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  tooltip: lockAction ? 'Kunci aplikasi' : 'Keluar',
                  onPressed: onLogout,
                  icon: Icon(
                    lockAction ? Icons.lock_outline : Icons.logout_outlined,
                    size: 20,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _MonthStepButton extends StatelessWidget {
  const _MonthStepButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SketchPressable(
      onTap: onTap,
      semanticLabel: label,
      child: SizedBox(
        width: AppSpacing.minTouchTarget,
        height: AppSpacing.minTouchTarget,
        child: Icon(icon, size: 18, color: AppColors.ink),
      ),
    );
  }
}
