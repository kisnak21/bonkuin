import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/monthly_report.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:material_ui/material_ui.dart';

class MonthlyCategoryBarRow extends StatelessWidget {
  const MonthlyCategoryBarRow({
    super.key,
    required this.share,
    required this.isTopRank,
    required this.disableAnimations,
  });

  final MonthlyCategoryShare share;
  final bool isTopRank;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    final label = share.count > 0
        ? '${share.category.label} (${share.count}x)'
        : share.category.label;
    final formattedAmount = RupiahFormatter.format(share.amount);
    final metricText = '$formattedAmount · ${share.percent}%';
    final semanticLabel = share.count > 0
        ? '${share.category.label}, ${share.count} transaksi, $formattedAmount, ${share.percent} persen'
        : '${share.category.label}, belum ada transaksi, $formattedAmount, 0 persen';

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: semanticLabel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              return SizedBox(
                width: constraints.maxWidth,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.ui(
                          size: 13,
                          weight: isTopRank ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                      child: Text(
                        metricText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.amountStyle(
                          size: 12,
                          weight: isTopRank ? FontWeight.w700 : FontWeight.w600,
                          color: isTopRank ? AppColors.ink : AppColors.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Container(
              height: 8,
              color: AppColors.surfaceMuted,
              alignment: Alignment.centerLeft,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final fillWidth =
                      constraints.maxWidth * share.fraction.clamp(0.0, 1.0);
                  return AnimatedContainer(
                    duration: disableAnimations
                        ? Duration.zero
                        : AppDurations.normal,
                    curve: AppDurations.curve,
                    width: fillWidth,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isTopRank
                          ? AppColors.accentPressed
                          : AppColors.inkMuted,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
