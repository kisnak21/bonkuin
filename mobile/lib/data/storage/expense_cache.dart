import 'package:bonkuin/data/models/cached_expense_month.dart';
import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/storage/user_data_storage.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';

class ExpenseCache {
  ExpenseCache({this.storage});

  final UserDataStorage? storage;
  final Map<String, CachedExpenseMonth> _months = {};

  Future<CachedExpenseMonth?> read(String month) async {
    final remembered = _months[month];
    if (remembered != null) return remembered;
    try {
      final json = await storage?.read('expenses:$month');
      if (json == null) return null;
      final cached = CachedExpenseMonth.fromJson(json);
      if (cached.expenses.any(
        (expense) => RupiahFormatter.formatYearMonth(expense.spentAt) != month,
      )) {
        return null;
      }
      // A newer in-memory write may have completed while disk was being read.
      return _months.putIfAbsent(month, () => cached);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String month, CachedExpenseMonth cached) async {
    _months[month] = cached;
    try {
      await storage?.write('expenses:$month', cached.toJson());
    } catch (_) {
      // A failed cache write must not turn a successful API operation into an error.
    }
  }

  Future<void> remove(ExpenseModel expense, DateTime updatedAt) async {
    final month = RupiahFormatter.formatYearMonth(expense.spentAt);
    final loaded = await read(month);
    final cached = _months[month] ?? loaded;
    if (cached == null) return;
    await save(
      month,
      CachedExpenseMonth(
        expenses: cached.expenses
            .where((item) => item.id != expense.id)
            .toList(),
        updatedAt: updatedAt,
      ),
    );
  }

  Future<void> upsert(ExpenseModel expense, DateTime updatedAt) async {
    final month = RupiahFormatter.formatYearMonth(expense.spentAt);
    final loaded = await read(month);
    final cached = _months[month] ?? loaded;
    if (cached == null) return;
    await save(
      month,
      CachedExpenseMonth(
        expenses: [
          ...cached.expenses.where((item) => item.id != expense.id),
          expense,
        ],
        updatedAt: updatedAt,
      ),
    );
  }

  Future<void> flush() async {
    await storage?.flush();
  }
}
