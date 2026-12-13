import 'package:bonkuin/data/models/expense_model.dart';
import 'package:equatable/equatable.dart';

class MonthlyCategoryShare extends Equatable {
  const MonthlyCategoryShare({
    required this.category,
    required this.amount,
    required this.count,
    required this.percent,
    required this.fraction,
  });

  final ExpenseCategory category;
  final int amount;
  final int count;
  final int percent;
  final double fraction;

  @override
  List<Object?> get props => [category, amount, count, percent, fraction];
}

class MonthlyReportSummary extends Equatable {
  const MonthlyReportSummary({
    required this.totalAmount,
    required this.transactionCount,
    required this.categories,
    required this.topCategories,
  });

  final int totalAmount;
  final int transactionCount;
  final List<MonthlyCategoryShare> categories;
  final List<MonthlyCategoryShare> topCategories;

  bool get isTopTied => topCategories.length > 1;

  @override
  List<Object?> get props => [
    totalAmount,
    transactionCount,
    categories,
    topCategories,
  ];
}

/// Aggregates monthly spending per category sorted from highest to lowest amount.
MonthlyReportSummary calculateMonthlyReport(List<ExpenseModel> expenses) {
  final totals = {for (final c in ExpenseCategory.values) c: 0};
  final counts = {for (final c in ExpenseCategory.values) c: 0};
  var grandTotal = 0;

  for (final expense in expenses) {
    final safeAmount = expense.amount < 0 ? 0 : expense.amount;
    totals[expense.category] = totals[expense.category]! + safeAmount;
    counts[expense.category] = counts[expense.category]! + 1;
    grandTotal += safeAmount;
  }

  final sortedCategories = [...ExpenseCategory.values]
    ..sort((a, b) {
      final byAmount = totals[b]!.compareTo(totals[a]!);
      return byAmount != 0 ? byAmount : a.index.compareTo(b.index);
    });

  final percents = _allocatePercents(
    sortedCategories: sortedCategories,
    totals: totals,
    grandTotal: grandTotal,
  );

  final shares = <MonthlyCategoryShare>[
    for (var i = 0; i < sortedCategories.length; i++)
      MonthlyCategoryShare(
        category: sortedCategories[i],
        amount: totals[sortedCategories[i]]!,
        count: counts[sortedCategories[i]]!,
        percent: percents[i],
        fraction: grandTotal == 0
            ? 0.0
            : totals[sortedCategories[i]]! / grandTotal,
      ),
  ];

  final maxAmount = shares.isEmpty ? 0 : shares.first.amount;
  final topShares = grandTotal <= 0
      ? const <MonthlyCategoryShare>[]
      : shares.where((s) => s.amount == maxAmount).toList(growable: false);

  return MonthlyReportSummary(
    totalAmount: grandTotal,
    transactionCount: expenses.length,
    categories: List.unmodifiable(shares),
    topCategories: List.unmodifiable(topShares),
  );
}

List<int> _allocatePercents({
  required List<ExpenseCategory> sortedCategories,
  required Map<ExpenseCategory, int> totals,
  required int grandTotal,
}) {
  if (grandTotal <= 0) {
    return List<int>.filled(sortedCategories.length, 0);
  }

  final floors = <int>[];
  final remainders = <int>[];
  var allocated = 0;

  for (final category in sortedCategories) {
    final scaled = totals[category]! * 100;
    final base = scaled ~/ grandTotal;
    floors.add(base);
    remainders.add(scaled % grandTotal);
    allocated += base;
  }

  var remaining = 100 - allocated;
  if (remaining <= 0) return floors;

  final candidateIndices = [
    for (var i = 0; i < sortedCategories.length; i++)
      if (totals[sortedCategories[i]]! > 0) i,
  ]..sort((a, b) {
    final byRemainder = remainders[b].compareTo(remainders[a]);
    return byRemainder != 0 ? byRemainder : a.compareTo(b);
  });

  var cursor = 0;
  while (remaining > 0 && candidateIndices.isNotEmpty) {
    final idx = candidateIndices[cursor % candidateIndices.length];
    floors[idx] += 1;
    remaining -= 1;
    cursor += 1;
  }
  return floors;
}
