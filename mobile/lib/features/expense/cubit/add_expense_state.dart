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
    this.isRestoring = false,
    this.hasPendingSubmission = false,
    this.draftErrorMessage,
  });

  final int amount;
  final ExpenseCategory category;
  final String note;
  final bool isSubmitting;
  final String? errorMessage;
  final DateTime? spentAt;
  final bool isRestoring;
  final bool hasPendingSubmission;
  final String? draftErrorMessage;

  AddExpenseState copyWith({
    int? amount,
    ExpenseCategory? category,
    String? note,
    bool? isSubmitting,
    String? errorMessage,
    bool clearErrorMessage = false,
    DateTime? spentAt,
    bool? isRestoring,
    bool? hasPendingSubmission,
    String? draftErrorMessage,
    bool clearDraftErrorMessage = false,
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
      isRestoring: isRestoring ?? this.isRestoring,
      hasPendingSubmission: hasPendingSubmission ?? this.hasPendingSubmission,
      draftErrorMessage: clearDraftErrorMessage
          ? null
          : draftErrorMessage ?? this.draftErrorMessage,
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
    isRestoring,
    hasPendingSubmission,
    draftErrorMessage,
  ];
}
