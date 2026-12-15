import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/features/expense/cubit/add_expense_cubit.dart';
import 'package:bonkuin/features/expense/widgets/expense_form_fields.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class AddExpenseSheet extends StatefulWidget {
  const AddExpenseSheet({super.key});

  static Future<ExpenseModel?> show(
    BuildContext context, {
    required ExpenseRepository repository,
    ExpenseModel? expense,
  }) {
    return showModalBottomSheet<ExpenseModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider(
        create: (_) => AddExpenseCubit(
          expenseRepository: repository,
          initialExpense: expense,
        ),
        child: const AddExpenseSheet(),
      ),
    );
  }

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  late final _noteController = TextEditingController(
    text: context.read<AddExpenseCubit>().state.note,
  );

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
            child: ExpenseFormFields(
              noteController: _noteController,
              onSubmit: _submit,
            ),
          ),
        ),
      ),
    );
  }
}
