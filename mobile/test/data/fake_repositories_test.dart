import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/models/split_bill_model.dart';
import 'package:bonkuin/data/repositories/fake/fake_auth_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_split_bill_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FakeAuthRepository', () {
    test('rejects invalid email or short password', () async {
      final repo = FakeAuthRepository(delay: Duration.zero);

      expect(
        () => repo.login(email: 'invalid-email', password: 'secret'),
        throwsA(isA<Exception>()),
      );
      expect(
        () => repo.login(email: 'kresna@bonkuin.id', password: '123'),
        throwsA(isA<Exception>()),
      );
      expect(await repo.currentUser(), isNull);
    });

    test('logs in valid user and clears session on logout', () async {
      final repo = FakeAuthRepository(delay: Duration.zero);

      final user = await repo.login(
        email: 'kresna@bonkuin.id',
        password: 'password123',
      );

      expect(user.email, 'kresna@bonkuin.id');
      expect(await repo.currentUser(), user);

      await repo.logout();
      expect(await repo.currentUser(), isNull);
    });
  });

  group('FakeExpenseRepository', () {
    test('seeds current month dummy expenses and supports create/delete', () async {
      final now = DateTime(2026, 12, 13);
      final repo = FakeExpenseRepository(delay: Duration.zero, clock: () => now);

      final decExpenses = await repo.fetchByMonth('2026-12');
      expect(decExpenses, isNotEmpty);

      final created = await repo.createExpense(
        amount: 25000,
        category: ExpenseCategory.ngopi,
        note: 'Kopi susu',
        spentAt: now,
      );
      final updated = await repo.fetchByMonth('2026-12');
      expect(updated.any((e) => e.id == created.id), isTrue);

      await repo.deleteExpense(created.id);
      final afterDelete = await repo.fetchByMonth('2026-12');
      expect(afterDelete.any((e) => e.id == created.id), isFalse);
    });

    test('throws on delete when simulateDeleteFailure is enabled', () async {
      final now = DateTime(2026, 12, 13);
      final repo = FakeExpenseRepository(
        delay: Duration.zero,
        clock: () => now,
      );
      final items = await repo.fetchByMonth('2026-12');
      repo.simulateDeleteFailureOnce = true;

      await expectLater(
        repo.deleteExpense(items.first.id),
        throwsA(isA<Exception>()),
      );
      final afterFailedDelete = await repo.fetchByMonth('2026-12');
      expect(afterFailedDelete.any((e) => e.id == items.first.id), isTrue);
    });

    test('clamps current-month seeded expenses inside ref month when ref.day == 1', () async {
      final firstOfMonth = DateTime(2026, 3, 1);
      final repo = FakeExpenseRepository(
        delay: Duration.zero,
        clock: () => firstOfMonth,
      );

      final marchItems = await repo.fetchByMonth('2026-03');
      final febItems = await repo.fetchByMonth('2026-02');

      expect(marchItems.length, 4);
      expect(febItems.length, 1);
    });
  });

  group('FakeSplitBillRepository', () {
    test('saves split bill and creates split_bill expense when saveMyShare is true', () async {
      final now = DateTime(2026, 12, 13);
      final expenseRepo = FakeExpenseRepository(
        delay: Duration.zero,
        clock: () => now,
        initialExpenses: const [],
      );
      final splitRepo = FakeSplitBillRepository(
        expenseRepository: expenseRepo,
        delay: Duration.zero,
        clock: () => now,
      );

      final response = await splitRepo.saveSplitBill(
        const SaveSplitBillInput(
          title: '',
          taxPercent: 10,
          deliveryFee: 12000,
          myName: 'Aku',
          saveMyShare: true,
          items: [
            SplitBillItemInput(
              id: '1',
              name: 'Ayam bakar',
              price: 30000,
              participants: ['Aku', 'Budi'],
            ),
          ],
        ),
      );

      expect(response.title, 'Split Bill');
      expect(response.result.grandTotal, 45000);
      expect(response.savedExpense, isNotNull);
      expect(response.savedExpense!.amount, 22500);
      expect(response.savedExpense!.source, ExpenseSource.splitBill);
      expect(response.savedExpense!.category, ExpenseCategory.makan);
      expect(response.savedExpense!.note, 'Split Bill');

      final expenses = await expenseRepo.fetchByMonth('2026-12');
      expect(expenses.length, 1);
      expect(expenses.first.amount, 22500);
    });

    test('skips expense creation when saveMyShare is false', () async {
      final now = DateTime(2026, 12, 13);
      final expenseRepo = FakeExpenseRepository(
        delay: Duration.zero,
        clock: () => now,
        initialExpenses: const [],
      );
      final splitRepo = FakeSplitBillRepository(
        expenseRepository: expenseRepo,
        delay: Duration.zero,
        clock: () => now,
      );

      final response = await splitRepo.saveSplitBill(
        const SaveSplitBillInput(
          title: 'Ramen',
          taxPercent: 0,
          deliveryFee: 0,
          myName: 'Aku',
          saveMyShare: false,
          items: [
            SplitBillItemInput(
              id: '1',
              name: 'Ramen',
              price: 40000,
              participants: ['Aku', 'Budi'],
            ),
          ],
        ),
      );

      expect(response.savedExpense, isNull);
      expect(await expenseRepo.fetchByMonth('2026-12'), isEmpty);
    });
  });
}
