import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/features/home/widgets/expense_row.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/theme/sketch_painters.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:material_ui/material_ui.dart';

class ExpenseGroupList extends StatelessWidget {
  const ExpenseGroupList({
    super.key,
    required this.expenses,
    required this.onDeleteExpense,
    required this.onEditExpense,
  });

  final List<ExpenseModel> expenses;
  final ValueChanged<ExpenseModel> onDeleteExpense;
  final ValueChanged<ExpenseModel> onEditExpense;

  @override
  Widget build(BuildContext context) {
    final groups = _groupByDate(expenses);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final group in groups) ...[
          _DateGroupHeader(date: group.date, items: group.items),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: SketchSurface(
              child: Column(
                children: [
                  for (var i = 0; i < group.items.length; i++) ...[
                    ExpenseRow(
                      key: ValueKey(group.items[i].id),
                      expense: group.items[i],
                      onDismissed: () => onDeleteExpense(group.items[i]),
                      onTap: () => onEditExpense(group.items[i]),
                    ),
                    if (i < group.items.length - 1)
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: ReceiptPerforationDivider(),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ],
    );
  }

  List<({DateTime date, List<ExpenseModel> items})> _groupByDate(
    List<ExpenseModel> items,
  ) {
    final grouped = <DateTime, List<ExpenseModel>>{};
    for (final item in items) {
      final key = DateTime(
        item.spentAt.year,
        item.spentAt.month,
        item.spentAt.day,
      );
      grouped.putIfAbsent(key, () => []).add(item);
    }
    return grouped.entries
        .map((e) => (date: e.key, items: e.value))
        .toList(growable: false);
  }
}

class _DateGroupHeader extends StatelessWidget {
  const _DateGroupHeader({required this.date, required this.items});

  final DateTime date;
  final List<ExpenseModel> items;

  @override
  Widget build(BuildContext context) {
    final dayTotal = items.fold<int>(0, (sum, item) => sum + item.amount);
    return Row(
      children: [
        Expanded(
          child: Text(
            RupiahFormatter.formatGroupDate(date),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.sketchNote(size: 16, color: AppColors.ink),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          RupiahFormatter.format(dayTotal),
          style: AppTypography.amountStyle(
            size: 13,
            weight: FontWeight.w600,
            color: AppColors.inkMuted,
          ),
        ),
      ],
    );
  }
}
