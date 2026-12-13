import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:material_ui/material_ui.dart';

class QuickActionRow extends StatelessWidget {
  const QuickActionRow({
    super.key,
    required this.onTapAdd,
    required this.onTapSplitBill,
  });

  final VoidCallback onTapAdd;
  final VoidCallback onTapSplitBill;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: SketchPressable(
            onTap: onTapAdd,
            semanticLabel: 'Catat pengeluaran',
            builder: (context, isPressed) => SketchSurface(
              backgroundColor: isPressed
                  ? AppColors.accentPressed
                  : AppColors.accent,
              offsetColor: AppColors.ink,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add, size: 18, color: AppColors.ink),
                    const SizedBox(width: AppSpacing.xs + 2),
                    Flexible(
                      child: Text(
                        'Catat',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ui(
                          size: 15,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          flex: 2,
          child: SketchPressable(
            onTap: onTapSplitBill,
            semanticLabel: 'Split Bill',
            builder: (context, isPressed) => SketchSurface(
              backgroundColor: isPressed
                  ? AppColors.surfaceMuted
                  : AppColors.surface,
              offsetColor: AppColors.sketchOffsetMuted,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                child: Center(
                  child: Text(
                    'Split Bill',
                    style: AppTypography.ui(size: 15, weight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
