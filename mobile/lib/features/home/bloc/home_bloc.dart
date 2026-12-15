import 'dart:async';

import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/models/cached_expense_month.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/data/storage/expense_cache.dart';
import 'package:bonkuin/data/storage/user_data_storage.dart';
import 'package:bonkuin/features/home/bloc/home_event.dart';
import 'package:bonkuin/features/home/bloc/home_state.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({
    required this.expenseRepository,
    String? initialMonth,
    this.undoDuration = const Duration(seconds: 5),
    this.userDataStorage,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       _cache = ExpenseCache(storage: userDataStorage),
       super(
         HomeState(
           selectedMonth:
               initialMonth ?? RupiahFormatter.formatYearMonth(DateTime.now()),
         ),
       ) {
    on<HomeStarted>(_onStarted);
    on<HomeMonthChanged>(_onMonthChanged);
    on<HomeRefreshed>(_onRefreshed);
    on<HomeExpenseAdded>(_onExpenseAdded);
    on<HomeExpenseDeleted>(_onExpenseDeleted);
    on<HomeExpenseDeletionRequested>(_onDeletionRequested);
    on<HomeExpenseDeletionUndone>(_onDeletionUndone);
    on<HomeErrorDismissed>(_onErrorDismissed);
  }

  final ExpenseRepository expenseRepository;
  final Duration undoDuration;
  final UserDataStorage? userDataStorage;
  final DateTime Function() _clock;
  final ExpenseCache _cache;
  final Set<int> _hiddenExpenseIds = {};
  final Map<
    int,
    ({ExpenseModel expense, Completer<bool> decision, Completer<void> finished})
  >
  _pendingDeletions = {};
  int _loadToken = 0;
  int _mutationRevision = 0;

  List<ExpenseModel> get _undoableExpenses => List.unmodifiable(
    _pendingDeletions.values
        .where((pending) => !pending.decision.isCompleted)
        .map((pending) => pending.expense),
  );

  Future<void> flushPendingDeletions() async {
    final pending = _pendingDeletions.values.toList();
    for (final deletion in pending) {
      if (!deletion.decision.isCompleted) deletion.decision.complete(true);
    }
    await Future.wait(pending.map((deletion) => deletion.finished.future));
  }

  @override
  Future<void> close() async {
    await flushPendingDeletions();
    await _cache.flush();
    await super.close();
  }

  Future<void> _onDeletionRequested(
    HomeExpenseDeletionRequested event,
    Emitter<HomeState> emit,
  ) async {
    final expense = event.expense;
    if (_hiddenExpenseIds.contains(expense.id)) return;
    final decision = Completer<bool>();
    final finished = Completer<void>();
    _pendingDeletions[expense.id] = (
      expense: expense,
      decision: decision,
      finished: finished,
    );
    _hiddenExpenseIds.add(expense.id);
    final remaining = state.expenses
        .where((item) => item.id != expense.id)
        .toList();
    emit(
      state.copyWith(
        expenses: List.unmodifiable(remaining),
        monthTotal: _sum(remaining),
        status: remaining.isEmpty ? HomeStatus.empty : HomeStatus.loaded,
        pendingDeletions: _undoableExpenses,
        clearActionError: true,
        clearLastFailedDelete: true,
      ),
    );
    final timer = Timer(undoDuration, () => decision.complete(true));
    try {
      final shouldDelete = await decision.future;
      timer.cancel();
      emit(state.copyWith(pendingDeletions: _undoableExpenses));
      if (shouldDelete) {
        await _onExpenseDeleted(HomeExpenseDeleted(expense), emit);
      } else {
        _hiddenExpenseIds.remove(expense.id);
        if (RupiahFormatter.formatYearMonth(expense.spentAt) ==
            state.selectedMonth) {
          final restored = _sorted([
            ...state.expenses.where((item) => item.id != expense.id),
            expense,
          ]);
          emit(
            state.copyWith(
              expenses: restored,
              monthTotal: _sum(restored),
              status: HomeStatus.loaded,
            ),
          );
        }
      }
    } finally {
      timer.cancel();
      _pendingDeletions.remove(expense.id);
      finished.complete();
    }
  }

  void _onDeletionUndone(
    HomeExpenseDeletionUndone event,
    Emitter<HomeState> emit,
  ) {
    final pending = _pendingDeletions[event.id];
    if (pending != null && !pending.decision.isCompleted) {
      pending.decision.complete(false);
    }
  }

  Future<void> _onStarted(HomeStarted event, Emitter<HomeState> emit) async {
    final targetMonth = event.initialMonth ?? state.selectedMonth;
    await _loadMonth(targetMonth, emit);
  }

  Future<void> _onMonthChanged(
    HomeMonthChanged event,
    Emitter<HomeState> emit,
  ) async {
    await _loadMonth(event.yearMonth, emit);
  }

  Future<void> _onRefreshed(
    HomeRefreshed event,
    Emitter<HomeState> emit,
  ) async {
    await _loadMonth(state.selectedMonth, emit);
  }

  Future<void> _onExpenseAdded(
    HomeExpenseAdded event,
    Emitter<HomeState> emit,
  ) async {
    _mutationRevision++;
    final previous = event.previousExpense;
    if (previous != null &&
        RupiahFormatter.formatYearMonth(previous.spentAt) !=
            RupiahFormatter.formatYearMonth(event.expense.spentAt)) {
      await _cache.remove(previous, _clock());
    }
    await _cache.upsert(event.expense, _clock());
    if (emit.isDone) return;
    final expenseMonth = RupiahFormatter.formatYearMonth(event.expense.spentAt);
    if (expenseMonth != state.selectedMonth ||
        state.status == HomeStatus.initial ||
        state.status == HomeStatus.loading ||
        state.status == HomeStatus.error) {
      await _loadMonth(expenseMonth, emit);
      return;
    }

    final withoutDup = state.expenses
        .where((e) => e.id != event.expense.id)
        .toList();
    final updated = _sorted([event.expense, ...withoutDup]);
    emit(
      state.copyWith(
        status: updated.isEmpty ? HomeStatus.empty : HomeStatus.loaded,
        expenses: updated,
        monthTotal: _sum(updated),
        clearActionError: true,
        clearLastFailedDelete: true,
      ),
    );
  }

  Future<void> _onExpenseDeleted(
    HomeExpenseDeleted event,
    Emitter<HomeState> emit,
  ) async {
    _hiddenExpenseIds.add(event.expense.id);
    final targetMonth = RupiahFormatter.formatYearMonth(event.expense.spentAt);
    if (targetMonth == state.selectedMonth) {
      final optimistic = state.expenses
          .where((e) => e.id != event.expense.id)
          .toList();
      emit(
        state.copyWith(
          status: optimistic.isEmpty ? HomeStatus.empty : HomeStatus.loaded,
          expenses: List.unmodifiable(optimistic),
          monthTotal: _sum(optimistic),
          clearActionError: true,
          clearLastFailedDelete: true,
        ),
      );
    }

    try {
      await expenseRepository.deleteExpense(event.expense.id);
      _mutationRevision++;
      await _cache.remove(event.expense, _clock());
    } catch (error) {
      _hiddenExpenseIds.remove(event.expense.id);
      if (targetMonth != state.selectedMonth) {
        emit(
          state.copyWith(
            actionError: error.toString(),
            lastFailedDelete: event.expense,
          ),
        );
        return;
      }
      final current = state.expenses;
      final alreadyPresent = current.any((e) => e.id == event.expense.id);
      final restored = alreadyPresent
          ? current
          : _sorted([event.expense, ...current]);
      emit(
        state.copyWith(
          status: HomeStatus.loaded,
          expenses: restored,
          monthTotal: _sum(restored),
          actionError: error.toString(),
          lastFailedDelete: event.expense,
        ),
      );
    }
  }

  void _onErrorDismissed(HomeErrorDismissed event, Emitter<HomeState> emit) {
    emit(state.copyWith(clearActionError: true, clearLastFailedDelete: true));
  }

  Future<void> _loadMonth(String yearMonth, Emitter<HomeState> emit) async {
    final token = ++_loadToken;
    final revision = _mutationRevision;
    final hasCurrent =
        state.selectedMonth == yearMonth &&
        (state.status == HomeStatus.loaded || state.status == HomeStatus.empty);
    emit(
      state.copyWith(
        selectedMonth: yearMonth,
        status: hasCurrent ? state.status : HomeStatus.loading,
        expenses: hasCurrent ? state.expenses : const [],
        monthTotal: hasCurrent ? state.monthTotal : 0,
        isRefreshing: hasCurrent,
        isStale: hasCurrent && state.isStale,
        clearLastUpdatedAt: !hasCurrent,
        clearErrorMessage: true,
        clearActionError: true,
        clearLastFailedDelete: true,
      ),
    );
    if (!hasCurrent) {
      final cached = await _cache.read(yearMonth);
      if (token != _loadToken || emit.isDone) return;
      if (cached != null) {
        final visible = _sorted(
          cached.expenses
              .where((item) => !_hiddenExpenseIds.contains(item.id))
              .toList(),
        );
        emit(
          state.copyWith(
            status: visible.isEmpty ? HomeStatus.empty : HomeStatus.loaded,
            expenses: visible,
            monthTotal: _sum(visible),
            isStale: true,
            isRefreshing: true,
            lastUpdatedAt: cached.updatedAt,
          ),
        );
      }
    }
    try {
      final fetched = await expenseRepository.fetchByMonth(yearMonth);
      final items = _sorted(
        fetched.where((item) => !_hiddenExpenseIds.contains(item.id)).toList(),
      );
      if (token != _loadToken || emit.isDone) return;
      if (revision != _mutationRevision) {
        await _loadMonth(yearMonth, emit);
        return;
      }
      final updatedAt = _clock();
      unawaited(
        _cache.save(
          yearMonth,
          CachedExpenseMonth(
            expenses: List.unmodifiable(fetched),
            updatedAt: updatedAt,
          ),
        ),
      );
      emit(
        state.copyWith(
          selectedMonth: yearMonth,
          status: items.isEmpty ? HomeStatus.empty : HomeStatus.loaded,
          expenses: items,
          monthTotal: _sum(items),
          isRefreshing: false,
          isStale: false,
          lastUpdatedAt: updatedAt,
          clearErrorMessage: true,
        ),
      );
    } catch (error) {
      if (token != _loadToken || emit.isDone) return;
      final hasSnapshot =
          state.status == HomeStatus.loaded || state.status == HomeStatus.empty;
      emit(
        state.copyWith(
          selectedMonth: yearMonth,
          status: hasSnapshot ? state.status : HomeStatus.error,
          isRefreshing: false,
          isStale: hasSnapshot,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  List<ExpenseModel> _sorted(List<ExpenseModel> items) {
    final copy = [...items]
      ..sort((a, b) {
        final dateCmp = b.spentAt.compareTo(a.spentAt);
        return dateCmp != 0 ? dateCmp : b.id.compareTo(a.id);
      });
    return List.unmodifiable(copy);
  }

  int _sum(List<ExpenseModel> items) =>
      items.fold<int>(0, (total, item) => total + item.amount);
}
