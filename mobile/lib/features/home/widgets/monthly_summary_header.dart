import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/theme/sketch_painters.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:material_ui/material_ui.dart';

class MonthlySummaryHeader extends StatelessWidget {
  const MonthlySummaryHeader({super.key, required this.monthTotal});

  final int monthTotal;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'catatan keluar bulan ini',
          style: AppTypography.sketchNote(size: 16, color: AppColors.inkMuted),
        ),
        const SizedBox(height: AppSpacing.xs),
        CustomPaint(
          painter: const HighlighterUnderlinePainter(strokeWidth: 8),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: disableAnimations
                ? Text(
                    RupiahFormatter.format(monthTotal),
                    style: AppTypography.amountStyle(
                      size: 32,
                      weight: FontWeight.w800,
                    ),
                  )
                : TweenAnimationBuilder<int>(
                    tween: IntTween(begin: 0, end: monthTotal),
                    duration: AppDurations.normal,
                    curve: AppDurations.curve,
                    builder: (context, value, _) {
                      return Text(
                        RupiahFormatter.format(value),
                        style: AppTypography.amountStyle(
                          size: 32,
                          weight: FontWeight.w800,
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
