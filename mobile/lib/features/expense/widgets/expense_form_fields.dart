import 'package:bonkuin/features/expense/cubit/add_expense_cubit.dart';
import 'package:bonkuin/features/expense/cubit/add_expense_state.dart';
import 'package:bonkuin/features/expense/widgets/amount_display.dart';
import 'package:bonkuin/features/expense/widgets/category_chips.dart';
import 'package:bonkuin/features/expense/widgets/custom_keypad.dart';
import 'package:bonkuin/features/expense/widgets/expense_date_picker.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_error_banner.dart';
import 'package:bonkuin/widgets/sketch_primary_button.dart';
import 'package:bonkuin/widgets/sketch_text_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class ExpenseFormFields extends StatelessWidget {
  const ExpenseFormFields({
    super.key,
    required this.noteController,
    required this.onSubmit,
  });

  final TextEditingController noteController;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddExpenseCubit, AddExpenseState>(
      builder: (context, state) {
        final cubit = context.read<AddExpenseCubit>();
        final canSave =
            state.amount > 0 && !state.isSubmitting && !state.isRestoring;
        final saveLabel = cubit.initialExpense == null
            ? 'Simpan Pengeluaran'
            : 'Simpan Perubahan';
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.sketchOffsetMuted,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (state.hasPendingSubmission) ...[
              Text(
                'Ada percobaan simpan yang belum dikonfirmasi. Lanjutkan dengan data yang sama untuk mengambil hasilnya.',
                style: AppTypography.ui(size: 13, color: AppColors.inkMuted),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (state.draftErrorMessage != null) ...[
              SketchErrorBanner(message: state.draftErrorMessage!),
              const SizedBox(height: AppSpacing.md),
            ],
            AmountDisplay(amount: state.amount),
            AbsorbPointer(
              absorbing: state.isSubmitting,
              child: Column(
                children: [
                  ExpenseDatePicker(
                    selected: state.spentAt,
                    onSelected: cubit.selectDate,
                  ),
                  CategoryChips(
                    selected: state.category,
                    onSelected: cubit.selectCategory,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SketchTextField(
                    label: 'Catatan (opsional)',
                    controller: noteController,
                    hint: 'Contoh: Kopi susu sore',
                    maxLength: 80,
                    enabled: !state.isSubmitting,
                    onChanged: cubit.updateNote,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  CustomKeypad(
                    onDigit: cubit.appendDigit,
                    onTripleZero: cubit.appendTripleZero,
                    onBackspace: cubit.backspace,
                    onClear: cubit.clearAmount,
                  ),
                ],
              ),
            ),
            if (state.errorMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              SketchErrorBanner(
                message: state.errorMessage!,
                onRetry: canSave ? onSubmit : null,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            SketchPrimaryButton(
              label: state.isSubmitting ? 'Menyimpan...' : saveLabel,
              semanticLabel: saveLabel,
              enabled: canSave,
              onTap: onSubmit,
            ),
          ],
        );
      },
    );
  }
}
