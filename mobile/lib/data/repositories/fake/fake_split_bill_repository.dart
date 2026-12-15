import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/models/split_bill_history.dart';
import 'package:bonkuin/data/models/split_bill_model.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/data/repositories/split_bill_repository.dart';
import 'package:bonkuin/utils/split_calculator.dart';

class FakeSplitBillException implements Exception {
  const FakeSplitBillException(this.message);
  final String message;

  @override
  String toString() => message;
}

class FakeSplitBillRepository implements SplitBillRepository {
  FakeSplitBillRepository({
    required this.expenseRepository,
    this.delay = const Duration(milliseconds: 200),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ExpenseRepository expenseRepository;
  final Duration delay;
  final DateTime Function() _clock;
  final List<SplitBillSaveResponse> savedBills = [];
  final List<SplitBillRecord> _history = [];

  @override
  Future<SplitBillHistoryPage> fetchHistory({
    int? beforeId,
    int limit = 20,
  }) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (limit < 1 || limit > 50) throw ArgumentError.value(limit, 'limit');
    final records = _history.reversed
        .where((record) => beforeId == null || record.summary.id < beforeId)
        .take(limit + 1)
        .toList();
    final items = records.take(limit).map((record) => record.summary).toList();
    return SplitBillHistoryPage(
      items: List.unmodifiable(items),
      nextBeforeId: records.length > limit ? items.last.id : null,
    );
  }

  @override
  Future<SplitBillRecord> fetchById(int id) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    for (final record in _history) {
      if (record.summary.id == id) return record;
    }
    throw const FakeSplitBillException('Tagihan tidak ditemukan.');
  }

  @override
  Future<SplitBillSaveResponse> saveSplitBill(
    SaveSplitBillInput input, {
    String? idempotencyKey,
    DateTime? spentAt,
  }) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);

    final result = calculateSplitBill(
      items: input.items.map((e) => e.toCalcItem()).toList(),
      taxPercent: input.taxPercent,
      deliveryFee: input.deliveryFee,
    );

    if (!result.isComplete || result.itemsSubtotal <= 0) {
      throw const FakeSplitBillException(
        'Lengkapi minimal 1 item beserta pesertanya terlebih dahulu.',
      );
    }

    final resolvedTitle = input.title.trim().isEmpty
        ? 'Split Bill'
        : input.title.trim();

    ExpenseModel? savedExpense;
    if (input.saveMyShare) {
      final myShare = result.perPerson.cast<SplitPersonShare?>().firstWhere(
        (p) => p?.name == input.myName,
        orElse: () => null,
      );
      if (myShare == null || myShare.total <= 0) {
        throw const FakeSplitBillException(
          'Porsi Anda Rp 0. Pilih minimal 1 item untuk porsi Anda.',
        );
      }

      savedExpense = await expenseRepository.createExpense(
        amount: myShare.total,
        category: input.category,
        note: resolvedTitle,
        spentAt: spentAt ?? _clock(),
        source: ExpenseSource.splitBill,
      );
    }

    final response = SplitBillSaveResponse(
      title: resolvedTitle,
      taxPercent: input.taxPercent,
      deliveryFee: input.deliveryFee,
      result: result,
      savedExpense: savedExpense,
    );
    savedBills.add(response);
    _history.add(
      SplitBillRecord(
        summary: SplitBillSummary(
          id: _history.length + 1,
          title: resolvedTitle,
          totalAmount: result.grandTotal,
          createdAt: _clock(),
        ),
        items: List.unmodifiable([
          for (var i = 0; i < input.items.length; i++)
            input.items[i].copyWith(
              name: input.items[i].name.trim().isEmpty
                  ? 'Item ${i + 1}'
                  : input.items[i].name.trim(),
              participants: List.unmodifiable(input.items[i].participants),
            ),
        ]),
        result: result,
      ),
    );
    return response;
  }
}
