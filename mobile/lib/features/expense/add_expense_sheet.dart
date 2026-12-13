import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/features/expense/cubit/add_expense_cubit.dart';
import 'package:bonkuin/features/expense/cubit/add_expense_state.dart';
import 'package:bonkuin/features/expense/widgets/amount_display.dart';
import 'package:bonkuin/features/expense/widgets/category_chips.dart';
import 'package:bonkuin/features/expense/widgets/custom_keypad.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_error_banner.dart';
import 'package:bonkuin/widgets/sketch_primary_button.dart';
import 'package:bonkuin/widgets/sketch_text_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class AddExpenseSheet extends StatefulWidget {
  const AddExpenseSheet({super.key});

  static Future<ExpenseModel?> show(
    BuildContext context, {
    required ExpenseRepository repository,
  }) {
    return showModalBottomSheet<ExpenseModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider(
        create: (_) => AddExpenseCubit(expenseRepository: repository),
        child: const AddExpenseSheet(),
      ),
    );
  }

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final created = await context.read<AddExpenseCubit>().submit();
    if (created != null && mounted) {
      Navigator.of(context).pop(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        key: const ValueKey('add-expense-surface'),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
          border: Border(
            top: BorderSide(color: AppColors.ink, width: AppBorders.inkWidth),
            left: BorderSide(color: AppColors.ink, width: AppBorders.inkWidth),
            right: BorderSide(color: AppColors.ink, width: AppBorders.inkWidth),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: BlocBuilder<AddExpenseCubit, AddExpenseState>(
              builder: (context, state) {
                final cubit = context.read<AddExpenseCubit>();
                final canSave = state.amount > 0 && !state.isSubmitting;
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
                    AmountDisplay(amount: state.amount),
                    const SizedBox(height: AppSpacing.lg),
                    CategoryChips(
                      selected: state.category,
                      onSelected: cubit.selectCategory,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SketchTextField(
                      label: 'Catatan (opsional)',
                      controller: _noteController,
                      hint: 'Contoh: Kopi susu sore',
                      maxLength: 80,
                      onChanged: cubit.updateNote,
                    ),
                    if (state.errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      SketchErrorBanner(
                        message: state.errorMessage!,
                        onRetry: canSave ? _submit : null,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    CustomKeypad(
                      onDigit: cubit.appendDigit,
                      onTripleZero: cubit.appendTripleZero,
                      onBackspace: cubit.backspace,
                      onClear: cubit.clearAmount,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    SketchPrimaryButton(
                      label: state.isSubmitting
                          ? 'Menyimpan...'
                          : 'Simpan Pengeluaran',
                      semanticLabel: 'Simpan Pengeluaran',
                      enabled: canSave,
                      onTap: _submit,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
