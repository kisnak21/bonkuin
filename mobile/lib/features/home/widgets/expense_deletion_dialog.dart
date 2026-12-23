import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:material_ui/material_ui.dart';

Future<bool> showExpenseDeletionConfirmationDialog(
  BuildContext context,
  ExpenseModel expense,
) async {
  final note = expense.note?.trim();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(
        'Hapus transaksi?',
        style: AppTypography.ui(size: 16, weight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              note == null || note.isEmpty ? expense.category.label : note,
              style: AppTypography.ui(size: 14, weight: FontWeight.w600),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              RupiahFormatter.format(expense.amount),
              style: AppTypography.amountStyle(
                size: 20,
                weight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${expense.category.label} · ${RupiahFormatter.formatGroupDate(expense.spentAt)}',
              style: AppTypography.ui(size: 12, color: AppColors.inkMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Opsi Urungkan akan muncul setelah kamu memilih Hapus.',
              style: AppTypography.ui(size: 13, color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(
            'Batal',
            style: AppTypography.ui(
              size: 14,
              weight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(
            'Hapus',
            style: AppTypography.ui(
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.expenseText,
            ),
          ),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
