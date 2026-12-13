import 'package:bonkuin/features/home/widgets/monthly_category_bar_row.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/theme/sketch_painters.dart';
import 'package:bonkuin/utils/monthly_report.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:material_ui/material_ui.dart';

class MonthlyReportCard extends StatelessWidget {
  const MonthlyReportCard({super.key, required this.summary});

  final MonthlyReportSummary summary;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final topAmount = summary.topCategories.isEmpty
        ? 0
        : summary.topCategories.first.amount;

    return SketchSurface(
      padding: const EdgeInsets.all(AppSpacing.lg),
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
                      'report keluar',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.sketchNote(
                        size: 16,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Text(
                        '${summary.transactionCount} transaksi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.amountStyle(
                          size: 12,
                          weight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: AppColors.ink),
            ),
            child: Text.rich(_buildHighlightSpan()),
          ),
          const ReceiptPerforationDivider(verticalPadding: AppSpacing.md),
          for (var i = 0; i < summary.categories.length; i++) ...[
            MonthlyCategoryBarRow(
              key: ValueKey(summary.categories[i].category),
              share: summary.categories[i],
              isTopRank: topAmount > 0 && summary.categories[i].amount == topAmount,
              disableAnimations: disableAnimations,
            ),
            if (i < summary.categories.length - 1)
              const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }

  TextSpan _buildHighlightSpan() {
    final uiStyle = AppTypography.ui(
      size: 13,
      weight: FontWeight.w700,
      color: AppColors.ink,
      height: 1.35,
    );
    final numStyle = AppTypography.amountStyle(
      size: 13,
      weight: FontWeight.w700,
      color: AppColors.ink,
      height: 1.35,
    );

    if (summary.topCategories.isEmpty || summary.totalAmount <= 0) {
      return TextSpan(
        style: uiStyle,
        children: [
          TextSpan(
            text: 'Belum ada pengeluaran bernilai di bulan ini.',
            style: uiStyle,
          ),
        ],
      );
    }
    if (!summary.isTopTied) {
      final top = summary.topCategories.single;
      return TextSpan(
        style: uiStyle,
        children: [
          TextSpan(
            text: 'Paling banyak di ${top.category.label} · ',
            style: uiStyle,
          ),
          TextSpan(text: RupiahFormatter.format(top.amount), style: numStyle),
          TextSpan(text: ' (${top.percent}%)', style: numStyle),
        ],
      );
    }
    final names = summary.topCategories.map((c) => c.category.label).join(', ');
    final amount = summary.topCategories.first.amount;
    return TextSpan(
      style: uiStyle,
      children: [
        TextSpan(text: 'Paling banyak (seri): $names · ', style: uiStyle),
        TextSpan(text: RupiahFormatter.format(amount), style: numStyle),
      ],
    );
  }
}
