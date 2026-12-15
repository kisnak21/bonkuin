import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:material_ui/material_ui.dart';

class ExpenseRow extends StatelessWidget {
  const ExpenseRow({
    super.key,
    required this.expense,
    required this.onDismissed,
    this.onTap,
  });

  final ExpenseModel expense;
  final VoidCallback onDismissed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final title = (expense.note == null || expense.note!.trim().isEmpty)
        ? expense.category.label
        : expense.note!;
    final subtitle = expense.source == ExpenseSource.splitBill
        ? '${expense.category.label} · Split Bill'
        : expense.category.label;

    return Dismissible(
      key: ValueKey('expense-${expense.id}'),
      direction: DismissDirection.endToStart,
      resizeDuration: disableAnimations ? Duration.zero : AppDurations.dismiss,
      onDismissed: (_) => onDismissed(),
      background: Container(
        color: AppColors.expenseText,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Icon(
              Icons.delete_outline,
              color: AppColors.surface,
              size: 18,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              'Hapus',
              style: AppTypography.ui(
                size: 13,
                weight: FontWeight.w700,
                color: AppColors.surface,
              ),
            ),
          ],
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md + 2,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.ui(
                        size: 14,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTypography.sketchNote(
                        size: 14,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                RupiahFormatter.format(expense.amount, negative: true),
                style: AppTypography.amountStyle(
                  size: 14,
                  weight: FontWeight.w700,
                  color: AppColors.expenseText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
