import 'package:bonkuin/data/models/expense_model.dart';

class CachedExpenseMonth {
  const CachedExpenseMonth({required this.expenses, required this.updatedAt});

  final List<ExpenseModel> expenses;
  final DateTime updatedAt;

  factory CachedExpenseMonth.fromJson(Map<String, dynamic> json) {
    return CachedExpenseMonth(
      expenses: List.unmodifiable(
        (json['items'] as List<dynamic>).map(
          (item) => ExpenseModel.fromJson(item as Map<String, dynamic>),
        ),
      ),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'updated_at': updatedAt.toIso8601String(),
    'items': expenses.map((expense) => expense.toJson()).toList(),
  };
}
