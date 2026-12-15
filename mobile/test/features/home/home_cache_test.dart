import 'dart:async';

import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/features/home/bloc/home_bloc.dart';
import 'package:bonkuin/features/home/bloc/home_event.dart';
import 'package:bonkuin/features/home/bloc/home_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bonkuin/data/storage/user_data_storage.dart';
import 'package:bonkuin/data/storage/expense_cache.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class _DelayedRefreshRepository extends FakeExpenseRepository {
  _DelayedRefreshRepository(List<ExpenseModel> items)
    : super(delay: Duration.zero, initialExpenses: items);
  Completer<List<ExpenseModel>>? nextFetch;

  @override
  Future<List<ExpenseModel>> fetchByMonth(String yearMonth) {
    final pending = nextFetch;
    nextFetch = null;
    return pending?.future ?? super.fetchByMonth(yearMonth);
  }
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  final expense = ExpenseModel(
    id: 1,
    amount: 25000,
    category: ExpenseCategory.ngopi,
    spentAt: DateTime(2026, 12, 15),
  );

  test('moving and deleting expenses updates the persisted months', () async {
    final storage = UserDataStorage(
      userId: 1,
      apiBaseUrl: 'https://bonkuin.vercel.app',
    );
    final repository = FakeExpenseRepository(
      delay: Duration.zero,
      initialExpenses: [expense],
    );
    final bloc = HomeBloc(
      expenseRepository: repository,
      initialMonth: '2026-12',
      userDataStorage: storage,
    );
    bloc.add(const HomeStarted());
    await bloc.stream.firstWhere((state) => state.status == HomeStatus.loaded);
    final moved = await repository.updateExpense(
      id: expense.id,
      amount: 30000,
      category: ExpenseCategory.makan,
      spentAt: DateTime(2026, 11, 30),
    );
    bloc.add(HomeExpenseAdded(moved, previousExpense: expense));
    await bloc.stream.firstWhere(
      (state) =>
          state.selectedMonth == '2026-11' &&
          state.status == HomeStatus.loaded &&
          !state.isRefreshing,
    );
    final cache = ExpenseCache(storage: storage);
    expect((await cache.read('2026-12'))?.expenses, isEmpty);
    expect((await cache.read('2026-11'))?.expenses, [moved]);
    bloc.add(HomeExpenseDeleted(moved));
    await bloc.stream.firstWhere((state) => state.expenses.isEmpty);
    await bloc.close();
    expect(
      (await ExpenseCache(storage: storage).read('2026-11'))?.expenses,
      isEmpty,
    );
  });

  test(
    'reopening home offline restores the last successful month and timestamp',
    () async {
      final storage = UserDataStorage(
        userId: 1,
        apiBaseUrl: 'https://bonkuin.vercel.app',
      );
      final repository = FakeExpenseRepository(
        delay: Duration.zero,
        initialExpenses: [expense],
      );
      final updatedAt = DateTime(2026, 12, 15, 12, 30);
      final first = HomeBloc(
        expenseRepository: repository,
        initialMonth: '2026-12',
        userDataStorage: storage,
        clock: () => updatedAt,
      );
      first.add(const HomeStarted());
      await first.stream.firstWhere(
        (state) => state.status == HomeStatus.loaded,
      );
      await first.close();
      repository.simulateFetchFailureOnce = true;
      final reopened = HomeBloc(
        expenseRepository: repository,
        initialMonth: '2026-12',
        userDataStorage: storage,
      );
      addTearDown(reopened.close);
      reopened.add(const HomeStarted());
      await reopened.stream.firstWhere((state) => state.errorMessage != null);
      expect(reopened.state.expenses, [expense]);
      expect(reopened.state.monthTotal, 25000);
      expect(reopened.state.lastUpdatedAt, updatedAt);
      expect(reopened.state.isStale, isTrue);
      expect(reopened.state.isRefreshing, isFalse);
    },
  );

  test(
    'an uncached month never displays the previous month after a failed fetch',
    () async {
      final repository = FakeExpenseRepository(
        delay: Duration.zero,
        initialExpenses: [expense],
      );
      final bloc = HomeBloc(
        expenseRepository: repository,
        initialMonth: '2026-12',
      );
      addTearDown(bloc.close);
      bloc.add(const HomeStarted());
      await bloc.stream.firstWhere(
        (state) => state.status == HomeStatus.loaded,
      );
      repository.simulateFetchFailureOnce = true;
      bloc.add(const HomeMonthChanged('2026-11'));
      await bloc.stream.firstWhere((state) => state.errorMessage != null);
      expect(bloc.state.expenses, isEmpty);
      expect(bloc.state.monthTotal, 0);
      expect(bloc.state.status, HomeStatus.error);
      expect(bloc.state.lastUpdatedAt, isNull);
    },
  );

  test(
    'a stale refresh response cannot overwrite a newly saved expense',
    () async {
      final repository = _DelayedRefreshRepository([expense]);
      final bloc = HomeBloc(
        expenseRepository: repository,
        initialMonth: '2026-12',
      );
      addTearDown(bloc.close);
      bloc.add(const HomeStarted());
      await bloc.stream.firstWhere(
        (state) => state.status == HomeStatus.loaded,
      );
      final delayed = Completer<List<ExpenseModel>>();
      repository.nextFetch = delayed;
      bloc.add(const HomeRefreshed());
      await bloc.stream.firstWhere((state) => state.isRefreshing);
      final created = await repository.createExpense(
        amount: 30000,
        category: ExpenseCategory.makan,
        spentAt: DateTime(2026, 12, 15),
      );
      bloc.add(HomeExpenseAdded(created));
      await bloc.stream.firstWhere((state) => state.expenses.length == 2);
      delayed.complete([expense]);
      await bloc.stream.firstWhere((state) => !state.isRefreshing);
      expect(bloc.state.expenses, hasLength(2));
      expect(bloc.state.monthTotal, 55000);
    },
  );

  test(
    'failed refresh preserves the current month records and total',
    () async {
      final repository = FakeExpenseRepository(
        delay: Duration.zero,
        initialExpenses: [expense],
      );
      final bloc = HomeBloc(
        expenseRepository: repository,
        initialMonth: '2026-12',
      );
      addTearDown(bloc.close);
      bloc.add(const HomeStarted());
      await bloc.stream.firstWhere(
        (state) => state.status == HomeStatus.loaded,
      );
      repository.simulateFetchFailureOnce = true;
      bloc.add(const HomeRefreshed());
      await bloc.stream.firstWhere((state) => state.errorMessage != null);
      expect(bloc.state.expenses, [expense]);
      expect(bloc.state.monthTotal, 25000);
      expect(bloc.state.status, HomeStatus.loaded);
    },
  );

  test(
    'returning to a cached month restores its own records on network failure',
    () async {
      final repository = FakeExpenseRepository(
        delay: Duration.zero,
        initialExpenses: [expense],
      );
      final bloc = HomeBloc(
        expenseRepository: repository,
        initialMonth: '2026-12',
      );
      addTearDown(bloc.close);
      bloc.add(const HomeStarted());
      await bloc.stream.firstWhere(
        (state) => state.status == HomeStatus.loaded,
      );
      bloc.add(const HomeMonthChanged('2026-11'));
      await bloc.stream.firstWhere((state) => state.status == HomeStatus.empty);
      repository.simulateFetchFailureOnce = true;
      bloc.add(const HomeMonthChanged('2026-12'));
      await bloc.stream.firstWhere((state) => state.errorMessage != null);
      expect(bloc.state.expenses, [expense]);
      expect(bloc.state.monthTotal, 25000);
      expect(bloc.state.selectedMonth, '2026-12');
    },
  );
}
