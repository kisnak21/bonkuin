import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/utils/monthly_report.dart';
import 'package:flutter_test/flutter_test.dart';

ExpenseModel _expense(int id, int amount, ExpenseCategory category) {
  return ExpenseModel(
    id: id,
    amount: amount,
    category: category,
    spentAt: DateTime(2026, 12, 13),
  );
}

void main() {
  group('calculateMonthlyReport', () {
    test('returns empty summary with zero shares for empty or zero-amount expenses', () {
      final emptyReport = calculateMonthlyReport(const []);
      expect(emptyReport.totalAmount, 0);
      expect(emptyReport.transactionCount, 0);
      expect(emptyReport.topCategories, isEmpty);
      expect(emptyReport.isTopTied, isFalse);
      expect(emptyReport.categories.length, ExpenseCategory.values.length);
      expect(emptyReport.categories.every((c) => c.amount == 0), isTrue);
      expect(emptyReport.categories.every((c) => c.percent == 0), isTrue);
      expect(emptyReport.categories.every((c) => c.fraction == 0.0), isTrue);

      final zeroReport = calculateMonthlyReport([
        _expense(1, 0, ExpenseCategory.ngopi),
      ]);
      expect(zeroReport.totalAmount, 0);
      expect(zeroReport.transactionCount, 1);
      expect(zeroReport.topCategories, isEmpty);
      expect(zeroReport.categories.every((c) => c.percent == 0), isTrue);
      expect(zeroReport.categories.every((c) => !c.fraction.isNaN), isTrue);
    });

    test('aggregates totals, sorts largest amount first, and identifies single top category', () {
      final report = calculateMonthlyReport([
        _expense(1, 20000, ExpenseCategory.ngopi),
        _expense(2, 30000, ExpenseCategory.makan),
        _expense(3, 30000, ExpenseCategory.ngopi),
        _expense(4, 20000, ExpenseCategory.lainnya),
      ]);

      expect(report.totalAmount, 100000);
      expect(report.transactionCount, 4);
      expect(report.isTopTied, isFalse);
      expect(
        report.topCategories.map((c) => c.category).toList(),
        [ExpenseCategory.ngopi],
      );
      expect(
        report.categories.map((c) => c.category).toList(),
        [
          ExpenseCategory.ngopi,
          ExpenseCategory.makan,
          ExpenseCategory.lainnya,
          ExpenseCategory.transport,
        ],
      );
      expect(report.categories.map((c) => c.amount).toList(), [50000, 30000, 20000, 0]);
      expect(report.categories.map((c) => c.count).toList(), [2, 1, 1, 0]);
      expect(report.categories.map((c) => c.percent).toList(), [50, 30, 20, 0]);
      expect(report.categories.first.fraction, closeTo(0.5, 0.0001));
    });

    test('allocates largest-remainder percentages summing to exactly 100', () {
      final report = calculateMonthlyReport([
        _expense(1, 10000, ExpenseCategory.makan),
        _expense(2, 10000, ExpenseCategory.ngopi),
        _expense(3, 10000, ExpenseCategory.transport),
      ]);

      final sumPercent = report.categories.fold<int>(0, (s, c) => s + c.percent);
      expect(sumPercent, 100);
      expect(report.categories.map((c) => c.percent).toList(), [34, 33, 33, 0]);
    });

    test('reports all top categories in enum order when highest spend ties', () {
      final report = calculateMonthlyReport([
        _expense(1, 25000, ExpenseCategory.ngopi),
        _expense(2, 25000, ExpenseCategory.makan),
        _expense(3, 10000, ExpenseCategory.transport),
      ]);

      expect(report.isTopTied, isTrue);
      expect(
        report.topCategories.map((c) => c.category).toList(),
        [ExpenseCategory.makan, ExpenseCategory.ngopi],
      );
    });

    test('clamps negative amounts defensively to zero', () {
      final report = calculateMonthlyReport([
        _expense(1, -5000, ExpenseCategory.makan),
        _expense(2, 20000, ExpenseCategory.ngopi),
      ]);

      expect(report.totalAmount, 20000);
      expect(report.topCategories.single.category, ExpenseCategory.ngopi);
      expect(
        report.categories.firstWhere((c) => c.category == ExpenseCategory.makan).amount,
        0,
      );
    });

    test('breaks lower-rank ties deterministically by enum order', () {
      final report = calculateMonthlyReport([
        _expense(1, 50000, ExpenseCategory.makan),
        _expense(2, 10000, ExpenseCategory.lainnya),
        _expense(3, 10000, ExpenseCategory.ngopi),
      ]);

      expect(
        report.categories.map((c) => c.category).toList(),
        [
          ExpenseCategory.makan,
          ExpenseCategory.ngopi,
          ExpenseCategory.lainnya,
          ExpenseCategory.transport,
        ],
      );
      expect(report.topCategories.single.category, ExpenseCategory.makan);
    });

    test('keeps 0-percent bound valid under extreme 1 vs 99999 skew', () {
      final report = calculateMonthlyReport([
        _expense(1, 99999, ExpenseCategory.makan),
        _expense(2, 1, ExpenseCategory.ngopi),
      ]);

      expect(report.categories.map((c) => c.percent).toList(), [100, 0, 0, 0]);
    });
  });
}
