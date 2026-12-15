import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/network/idempotency_key.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/features/expense/cubit/add_expense_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AddExpenseCubit extends Cubit<AddExpenseState> {
  AddExpenseCubit({
    required this.expenseRepository,
    this.initialExpense,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(
         AddExpenseState(
           amount: initialExpense?.amount ?? 0,
           category: initialExpense?.category ?? ExpenseCategory.makan,
           note: initialExpense?.note ?? '',
           spentAt: initialExpense?.spentAt,
         ),
       );

  static const int maxAmount = 999999999;

  final ExpenseRepository expenseRepository;
  final ExpenseModel? initialExpense;
  final DateTime Function() _clock;
  ({int amount, ExpenseCategory category, String note})? _pendingValues;
  String? _pendingKey;
  DateTime? _pendingSpentAt;

  void appendDigit(int digit) {
    if (digit < 0 || digit > 9) return;
    if (state.amount == 0 && digit == 0) return;
    final next = state.amount * 10 + digit;
    if (next > maxAmount) return;
    emit(state.copyWith(amount: next, clearErrorMessage: true));
  }

  void appendTripleZero() {
    if (state.amount == 0) return;
    final next = state.amount * 1000;
    if (next > maxAmount) return;
    emit(state.copyWith(amount: next, clearErrorMessage: true));
  }

  void backspace() {
    if (state.amount == 0) return;
    emit(state.copyWith(amount: state.amount ~/ 10, clearErrorMessage: true));
  }

  void clearAmount() {
    emit(state.copyWith(amount: 0, clearErrorMessage: true));
  }

  void selectCategory(ExpenseCategory category) {
    emit(state.copyWith(category: category, clearErrorMessage: true));
  }

  void updateNote(String note) {
    emit(state.copyWith(note: note, clearErrorMessage: true));
  }

  void selectDate(DateTime date) {
    emit(
      state.copyWith(
        spentAt: DateTime(date.year, date.month, date.day),
        clearErrorMessage: true,
      ),
    );
  }

  Future<ExpenseModel?> submit() async {
    if (state.amount <= 0 || state.isSubmitting) return null;
    final values = (
      amount: state.amount,
      category: state.category,
      note: state.note.trim(),
    );
    final selectedDateChanged =
        state.spentAt != null && state.spentAt != _pendingSpentAt;
    if (_pendingValues != values || selectedDateChanged) {
      final now = state.spentAt ?? _clock();
      _pendingValues = values;
      _pendingKey = createIdempotencyKey();
      _pendingSpentAt = DateTime(now.year, now.month, now.day);
    }
    emit(state.copyWith(isSubmitting: true, clearErrorMessage: true));
    try {
      final expense = initialExpense;
      final ExpenseModel saved;
      if (expense == null) {
        saved = await expenseRepository.createExpense(
          amount: values.amount,
          category: values.category,
          note: values.note,
          spentAt: _pendingSpentAt!,
          idempotencyKey: _pendingKey,
        );
      } else {
        saved = await expenseRepository.updateExpense(
          id: expense.id,
          amount: values.amount,
          category: values.category,
          note: values.note,
          spentAt: _pendingSpentAt!,
        );
      }
      _pendingValues = null;
      emit(state.copyWith(isSubmitting: false));
      return saved;
    } catch (error) {
      emit(state.copyWith(isSubmitting: false, errorMessage: error.toString()));
      return null;
    }
  }
}
