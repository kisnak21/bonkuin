import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/data/storage/user_data_storage.dart';
import 'package:bonkuin/features/expense/cubit/add_expense_cubit.dart';
import 'package:bonkuin/features/expense/cubit/add_expense_state.dart';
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
    UserDataStorage? userDataStorage,
  }) {
    return showModalBottomSheet<ExpenseModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider(
        create: (_) => AddExpenseCubit(
          expenseRepository: repository,
          initialExpense: expense,
          userDataStorage: expense == null ? userDataStorage : null,
        ),
        child: const AddExpenseSheet(),
      ),
    );
  }

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(
      text: context.read<AddExpenseCubit>().state.note,
    );
  }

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
    return BlocConsumer<AddExpenseCubit, AddExpenseState>(
      listenWhen: (previous, current) =>
          previous.isRestoring && !current.isRestoring,
      listener: (context, state) => _noteController.text = state.note,
      builder: (context, state) => Padding(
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
              left: BorderSide(
                color: AppColors.ink,
                width: AppBorders.inkWidth,
              ),
              right: BorderSide(
                color: AppColors.ink,
                width: AppBorders.inkWidth,
              ),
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
              child: state.isRestoring
                  ? const Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : ExpenseFormFields(
                      noteController: _noteController,
                      onSubmit: _submit,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
