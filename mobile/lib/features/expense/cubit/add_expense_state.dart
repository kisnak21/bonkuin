import 'package:bonkuin/data/models/expense_model.dart';
import 'package:equatable/equatable.dart';

class AddExpenseState extends Equatable {
  const AddExpenseState({
    this.amount = 0,
    this.category = ExpenseCategory.makan,
    this.note = '',
    this.isSubmitting = false,
    this.errorMessage,
    this.spentAt,
  });

  final int amount;
  final ExpenseCategory category;
  final String note;
  final bool isSubmitting;
  final String? errorMessage;
  final DateTime? spentAt;

  AddExpenseState copyWith({
    int? amount,
    ExpenseCategory? category,
    String? note,
    bool? isSubmitting,
    String? errorMessage,
    bool clearErrorMessage = false,
    DateTime? spentAt,
  }) {
    return AddExpenseState(
      amount: amount ?? this.amount,
      category: category ?? this.category,
      note: note ?? this.note,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      spentAt: spentAt ?? this.spentAt,
    );
  }

  @override
  List<Object?> get props => [
    amount,
    category,
    note,
    isSubmitting,
    errorMessage,
    spentAt,
  ];
}
