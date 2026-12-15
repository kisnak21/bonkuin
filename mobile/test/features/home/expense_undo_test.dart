import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/features/home/bloc/home_bloc.dart';
import 'package:bonkuin/features/home/bloc/home_event.dart';
import 'package:bonkuin/features/home/bloc/home_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final first = ExpenseModel(
    id: 1,
    amount: 25000,
    category: ExpenseCategory.ngopi,
    spentAt: DateTime(2026, 12, 15),
  );
  final second = ExpenseModel(
    id: 2,
    amount: 30000,
    category: ExpenseCategory.makan,
    spentAt: DateTime(2026, 12, 15),
  );

  test(
    'undo restores totals and refresh keeps pending deletions hidden',
    () async {
      final repository = FakeExpenseRepository(
        delay: Duration.zero,
        initialExpenses: [first],
      );
      final bloc = HomeBloc(
        expenseRepository: repository,
        initialMonth: '2026-12',
        undoDuration: const Duration(hours: 1),
      );
      addTearDown(bloc.close);
      bloc.add(const HomeStarted());
      await bloc.stream.firstWhere(
        (state) => state.status == HomeStatus.loaded,
      );
      bloc.add(HomeExpenseDeletionRequested(first));
      await bloc.stream.firstWhere(
        (state) => state.pendingDeletions.isNotEmpty,
      );
      expect(bloc.state.monthTotal, 0);
      expect(await repository.fetchByMonth('2026-12'), hasLength(1));
      bloc.add(const HomeRefreshed());
      await bloc.stream.firstWhere((state) => state.status == HomeStatus.empty);
      expect(bloc.state.expenses, isEmpty);
      bloc.add(const HomeExpenseDeletionUndone(1));
      await bloc.stream.firstWhere((state) => state.expenses.isNotEmpty);
      expect(bloc.state.monthTotal, 25000);
      expect(bloc.state.pendingDeletions, isEmpty);
      expect(await repository.fetchByMonth('2026-12'), hasLength(1));
    },
  );

  test(
    'rapid deletions can undo one and commit the other independently',
    () async {
      final repository = FakeExpenseRepository(
        delay: Duration.zero,
        initialExpenses: [first, second],
      );
      final bloc = HomeBloc(
        expenseRepository: repository,
        initialMonth: '2026-12',
        undoDuration: const Duration(hours: 1),
      );
      addTearDown(bloc.close);
      bloc.add(const HomeStarted());
      await bloc.stream.firstWhere(
        (state) => state.status == HomeStatus.loaded,
      );
      bloc.add(HomeExpenseDeletionRequested(first));
      bloc.add(HomeExpenseDeletionRequested(second));
      await bloc.stream.firstWhere(
        (state) => state.pendingDeletions.length == 2,
      );
      bloc.add(const HomeExpenseDeletionUndone(1));
      await bloc.stream.firstWhere((state) => state.expenses.length == 1);
      await bloc.flushPendingDeletions();
      expect(await repository.fetchByMonth('2026-12'), [first]);
      expect(bloc.state.expenses, [first]);
      expect(bloc.state.monthTotal, 25000);
    },
  );

  test(
    'undo in another month keeps that month free of unrelated transactions',
    () async {
      final repository = FakeExpenseRepository(
        delay: Duration.zero,
        initialExpenses: [first],
      );
      final bloc = HomeBloc(
        expenseRepository: repository,
        initialMonth: '2026-12',
        undoDuration: const Duration(hours: 1),
      );
      addTearDown(bloc.close);
      bloc.add(const HomeStarted());
      await bloc.stream.firstWhere(
        (state) => state.status == HomeStatus.loaded,
      );
      bloc.add(HomeExpenseDeletionRequested(first));
      await bloc.stream.firstWhere(
        (state) => state.pendingDeletions.isNotEmpty,
      );
      bloc.add(const HomeMonthChanged('2026-11'));
      await bloc.stream.firstWhere(
        (state) =>
            state.selectedMonth == '2026-11' &&
            state.status == HomeStatus.empty,
      );
      bloc.add(const HomeExpenseDeletionUndone(1));
      await bloc.stream.firstWhere((state) => state.pendingDeletions.isEmpty);
      expect(bloc.state.expenses, isEmpty);
      bloc.add(const HomeMonthChanged('2026-12'));
      await bloc.stream.firstWhere(
        (state) => state.status == HomeStatus.loaded,
      );
      expect(bloc.state.expenses, [first]);
    },
  );

  test(
    'closing home flushes pending deletions before releasing the bloc',
    () async {
      final repository = FakeExpenseRepository(
        delay: Duration.zero,
        initialExpenses: [first],
      );
      final bloc = HomeBloc(
        expenseRepository: repository,
        initialMonth: '2026-12',
        undoDuration: const Duration(hours: 1),
      );
      bloc.add(const HomeStarted());
      await bloc.stream.firstWhere(
        (state) => state.status == HomeStatus.loaded,
      );
      bloc.add(HomeExpenseDeletionRequested(first));
      await bloc.stream.firstWhere(
        (state) => state.pendingDeletions.isNotEmpty,
      );
      await bloc.close();
      expect(await repository.fetchByMonth('2026-12'), isEmpty);
    },
  );
}
