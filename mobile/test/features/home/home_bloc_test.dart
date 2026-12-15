import 'package:bloc_test/bloc_test.dart';
import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/features/home/bloc/home_bloc.dart';
import 'package:bonkuin/features/home/bloc/home_event.dart';
import 'package:bonkuin/features/home/bloc/home_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _ControlledExpenseRepository implements ExpenseRepository {
  final List<ExpenseModel> items = [];
  final Map<String, Future<List<ExpenseModel>> Function()> monthFetchers = {};
  Future<void> Function(int id)? onDelete;

  @override
  Future<List<ExpenseModel>> fetchByMonth(String yearMonth) {
    final fetcher = monthFetchers[yearMonth];
    if (fetcher != null) return fetcher();
    return Future.value(List.unmodifiable(items));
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
    throw UnimplementedError();
  }

  @override
  Future<void> deleteExpense(int id) async {
    if (onDelete != null) return onDelete!(id);
    items.removeWhere((e) => e.id == id);
  }

  @override
  Future<ExpenseModel> updateExpense({
    required int id, required int amount, required ExpenseCategory category,
    String? note, required DateTime spentAt,
  }) async => throw UnimplementedError();
}

void main() {
  final dec13 = DateTime(2026, 12, 13);
  final dec12 = DateTime(2026, 12, 12);

  group('HomeBloc', () {
    blocTest<HomeBloc, HomeState>(
      'loads expenses for selected month and computes monthTotal',
      build: () {
        final repo = FakeExpenseRepository(
          delay: Duration.zero,
          clock: () => dec13,
          initialExpenses: [
            ExpenseModel(
              id: 1,
              amount: 25000,
              category: ExpenseCategory.ngopi,
              note: 'Kopi susu',
              spentAt: dec13,
            ),
            ExpenseModel(
              id: 2,
              amount: 45000,
              category: ExpenseCategory.makan,
              note: 'Nasi padang',
              spentAt: dec12,
            ),
          ],
        );
        return HomeBloc(expenseRepository: repo, initialMonth: '2026-12', clock: () => dec13);
      },
      act: (bloc) => bloc.add(const HomeStarted()),
      expect: () => [
        const HomeState(selectedMonth: '2026-12', status: HomeStatus.loading),
        HomeState(
          selectedMonth: '2026-12',
          status: HomeStatus.loaded,
          monthTotal: 70000,
          lastUpdatedAt: dec13,
          expenses: [
            ExpenseModel(
              id: 1,
              amount: 25000,
              category: ExpenseCategory.ngopi,
              note: 'Kopi susu',
              spentAt: dec13,
            ),
            ExpenseModel(
              id: 2,
              amount: 45000,
              category: ExpenseCategory.makan,
              note: 'Nasi padang',
              spentAt: dec12,
            ),
          ],
        ),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'emits empty status when month has no expenses',
      build: () => HomeBloc(
        clock: () => dec13,
        expenseRepository: FakeExpenseRepository(
          delay: Duration.zero,
          initialExpenses: const [],
        ),
        initialMonth: '2026-12',
      ),
      act: (bloc) => bloc.add(const HomeStarted()),
      expect: () => [
        const HomeState(selectedMonth: '2026-12', status: HomeStatus.loading),
        HomeState(
          selectedMonth: '2026-12',
          status: HomeStatus.empty,
          monthTotal: 0,
          expenses: [],
          lastUpdatedAt: dec13,
        ),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'optimistically removes item and rolls back if deleteExpense throws',
      build: () {
        final repo = FakeExpenseRepository(
          delay: Duration.zero,
          clock: () => dec13,
          initialExpenses: [
            ExpenseModel(
              id: 1,
              amount: 25000,
              category: ExpenseCategory.ngopi,
              note: 'Kopi susu',
              spentAt: dec13,
            ),
          ],
        );
        repo.simulateDeleteFailureOnce = true;
        return HomeBloc(expenseRepository: repo, initialMonth: '2026-12');
      },
      seed: () => HomeState(
        selectedMonth: '2026-12',
        status: HomeStatus.loaded,
        monthTotal: 25000,
        expenses: [
          ExpenseModel(
            id: 1,
            amount: 25000,
            category: ExpenseCategory.ngopi,
            note: 'Kopi susu',
            spentAt: dec13,
          ),
        ],
      ),
      act: (bloc) => bloc.add(
        HomeExpenseDeleted(
          ExpenseModel(
            id: 1,
            amount: 25000,
            category: ExpenseCategory.ngopi,
            note: 'Kopi susu',
            spentAt: dec13,
          ),
        ),
      ),
      expect: () => [
        const HomeState(
          selectedMonth: '2026-12',
          status: HomeStatus.empty,
          monthTotal: 0,
          expenses: [],
        ),
        HomeState(
          selectedMonth: '2026-12',
          status: HomeStatus.loaded,
          monthTotal: 25000,
          expenses: [
            ExpenseModel(
              id: 1,
              amount: 25000,
              category: ExpenseCategory.ngopi,
              note: 'Kopi susu',
              spentAt: dec13,
            ),
          ],
          actionError: 'Gagal menghapus transaksi. Data dikembalikan.',
          lastFailedDelete: ExpenseModel(
            id: 1,
            amount: 25000,
            category: ExpenseCategory.ngopi,
            note: 'Kopi susu',
            spentAt: dec13,
          ),
        ),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'switches month and reloads when HomeExpenseAdded is in a different month',
      build: () {
        final repo = FakeExpenseRepository(
          delay: Duration.zero,
          clock: () => dec13,
          initialExpenses: [
            ExpenseModel(
              id: 10,
              amount: 30000,
              category: ExpenseCategory.makan,
              note: 'Mie ayam',
              spentAt: dec13,
            ),
          ],
        );
        return HomeBloc(expenseRepository: repo, initialMonth: '2026-11', clock: () => dec13);
      },
      seed: () => const HomeState(
        selectedMonth: '2026-11',
        status: HomeStatus.empty,
      ),
      act: (bloc) => bloc.add(
        HomeExpenseAdded(
          ExpenseModel(
            id: 10,
            amount: 30000,
            category: ExpenseCategory.makan,
            note: 'Mie ayam',
            spentAt: dec13,
          ),
        ),
      ),
      expect: () => [
        const HomeState(selectedMonth: '2026-12', status: HomeStatus.loading),
        HomeState(
          selectedMonth: '2026-12',
          status: HomeStatus.loaded,
          monthTotal: 30000,
          lastUpdatedAt: dec13,
          expenses: [
            ExpenseModel(
              id: 10,
              amount: 30000,
              category: ExpenseCategory.makan,
              note: 'Mie ayam',
              spentAt: dec13,
            ),
          ],
        ),
      ],
    );

    test('concurrent delete rollback preserves subsequent successful delete', () async {
      final repo = _ControlledExpenseRepository();
      final item1 = ExpenseModel(
        id: 1,
        amount: 25000,
        category: ExpenseCategory.ngopi,
        note: 'Kopi',
        spentAt: dec13,
      );
      final item2 = ExpenseModel(
        id: 2,
        amount: 35000,
        category: ExpenseCategory.makan,
        note: 'Bakso',
        spentAt: dec13,
      );
      repo.items.addAll([item1, item2]);
      repo.onDelete = (id) async {
        if (id == 1) {
          await Future<void>.delayed(const Duration(milliseconds: 30));
          throw Exception('Gagal hapus 1');
        }
        repo.items.removeWhere((e) => e.id == id);
      };

      final bloc = HomeBloc(expenseRepository: repo, initialMonth: '2026-12');
      addTearDown(bloc.close);
      bloc.add(const HomeStarted());
      await Future<void>.delayed(const Duration(milliseconds: 5));

      bloc.add(HomeExpenseDeleted(item1));
      bloc.add(HomeExpenseDeleted(item2));
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(bloc.state.expenses.map((e) => e.id).toList(), [1]);
      expect(bloc.state.monthTotal, 25000);
    });

    test('rapid month switching discards stale slow fetch response', () async {
      final repo = _ControlledExpenseRepository();
      final decItem = ExpenseModel(
        id: 1,
        amount: 25000,
        category: ExpenseCategory.ngopi,
        spentAt: dec13,
      );
      final novItem = ExpenseModel(
        id: 2,
        amount: 50000,
        category: ExpenseCategory.makan,
        spentAt: DateTime(2026, 11, 20),
      );
      repo.monthFetchers['2026-12'] = () async {
        await Future<void>.delayed(const Duration(milliseconds: 40));
        return [decItem];
      };
      repo.monthFetchers['2026-11'] = () async {
        await Future<void>.delayed(const Duration(milliseconds: 5));
        return [novItem];
      };

      final bloc = HomeBloc(expenseRepository: repo, initialMonth: '2026-12');
      addTearDown(bloc.close);

      bloc.add(const HomeMonthChanged('2026-12'));
      bloc.add(const HomeMonthChanged('2026-11'));
      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(bloc.state.selectedMonth, '2026-11');
      expect(bloc.state.monthTotal, 50000);
      expect(bloc.state.expenses.map((e) => e.id).toList(), [2]);
    });
  });
}
