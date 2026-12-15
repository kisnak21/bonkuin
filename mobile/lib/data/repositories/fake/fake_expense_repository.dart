import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';

class FakeExpenseException implements Exception {
  const FakeExpenseException(this.message);
  final String message;

  @override
  String toString() => message;
}

class FakeExpenseRepository implements ExpenseRepository {
  FakeExpenseRepository({
    this.delay = const Duration(milliseconds: 180),
    DateTime Function()? clock,
    List<ExpenseModel>? initialExpenses,
  }) : _clock = clock ?? DateTime.now {
    final seed = initialExpenses ?? _defaultSeed(_clock());
    _items.addAll(seed);
    _nextId = seed.fold<int>(0, (maxId, e) => e.id > maxId ? e.id : maxId) + 1;
  }

  final Duration delay;
  final DateTime Function() _clock;
  final List<ExpenseModel> _items = [];
  late int _nextId;

  bool simulateFetchFailureOnce = false;
  bool simulateDeleteFailureOnce = false;

  @override
  Future<List<ExpenseModel>> fetchByMonth(String yearMonth) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (simulateFetchFailureOnce) {
      simulateFetchFailureOnce = false;
      throw const FakeExpenseException(
        'Gagal memuat catatan. Coba muat ulang sebentar lagi.',
      );
    }

    final filtered =
        _items
            .where(
              (e) => RupiahFormatter.formatYearMonth(e.spentAt) == yearMonth,
            )
            .toList()
          ..sort((a, b) {
            final dateCmp = b.spentAt.compareTo(a.spentAt);
            return dateCmp != 0 ? dateCmp : b.id.compareTo(a.id);
          });
    return List.unmodifiable(filtered);
  }

  @override
  Future<ExpenseModel> createExpense({
    required int amount,
    required ExpenseCategory category,
    String? note,
    required DateTime spentAt,
    ExpenseSource source = ExpenseSource.manual,
    String? idempotencyKey,
  }) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final normalizedNote = note?.trim();
    final created = ExpenseModel(
      id: _nextId++,
      amount: amount,
      category: category,
      note: (normalizedNote == null || normalizedNote.isEmpty)
          ? null
          : normalizedNote,
      spentAt: DateTime(spentAt.year, spentAt.month, spentAt.day),
      source: source,
    );
    _items.insert(0, created);
    return created;
  }

  @override
  Future<void> deleteExpense(int id) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (simulateDeleteFailureOnce) {
      simulateDeleteFailureOnce = false;
      throw const FakeExpenseException(
        'Gagal menghapus transaksi. Data dikembalikan.',
      );
    }
    _items.removeWhere((e) => e.id == id);
  }

  @override
  Future<ExpenseModel> updateExpense({
    required int id,
    required int amount,
    required ExpenseCategory category,
    String? note,
    required DateTime spentAt,
  }) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) {
      throw const FakeExpenseException('Pengeluaran tidak ditemukan.');
    }
    final trimmedNote = note?.trim();
    final updated = ExpenseModel(
      id: id,
      amount: amount,
      category: category,
      note: trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
      spentAt: DateTime(spentAt.year, spentAt.month, spentAt.day),
      source: _items[index].source,
    );
    _items[index] = updated;
    return updated;
  }

  static List<ExpenseModel> _defaultSeed(DateTime ref) {
    final today = DateTime(ref.year, ref.month, ref.day);
    final recentDayThisMonth = DateTime(
      ref.year,
      ref.month,
      ref.day > 1 ? ref.day - 1 : 1,
    );
    final earlierThisMonth = DateTime(ref.year, ref.month, 1);
    final prevMonth = DateTime(ref.year, ref.month - 1, 15);

    return [
      ExpenseModel(
        id: 1,
        amount: 25000,
        category: ExpenseCategory.ngopi,
        note: 'Kopi susu gula aren',
        spentAt: today,
      ),
      ExpenseModel(
        id: 2,
        amount: 48000,
        category: ExpenseCategory.makan,
        note: 'Ayam bakar + es teh',
        spentAt: today,
        source: ExpenseSource.splitBill,
      ),
      ExpenseModel(
        id: 3,
        amount: 18000,
        category: ExpenseCategory.transport,
        note: 'Ojek ke stasiun',
        spentAt: recentDayThisMonth,
      ),
      ExpenseModel(
        id: 4,
        amount: 64000,
        category: ExpenseCategory.lainnya,
        note: 'Belanja kebutuhan harian',
        spentAt: earlierThisMonth,
      ),
      ExpenseModel(
        id: 5,
        amount: 95000,
        category: ExpenseCategory.makan,
        note: 'Ramen bulan lalu',
        spentAt: prevMonth,
      ),
    ];
  }
}
