import 'package:bonkuin/data/models/expense_model.dart';

abstract interface class ExpenseRepository {
  Future<List<ExpenseModel>> fetchByMonth(String yearMonth);

  Future<ExpenseModel> createExpense({
    required int amount,
    required ExpenseCategory category,
    String? note,
    required DateTime spentAt,
    ExpenseSource source = ExpenseSource.manual,
    String? idempotencyKey,
  });

  Future<void> deleteExpense(int id);

  Future<ExpenseModel> updateExpense({
    required int id,
    required int amount,
    required ExpenseCategory category,
    String? note,
    required DateTime spentAt,
  });
}
