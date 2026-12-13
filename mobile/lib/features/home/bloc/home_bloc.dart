import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/features/home/bloc/home_event.dart';
import 'package:bonkuin/features/home/bloc/home_state.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({required this.expenseRepository, String? initialMonth})
    : super(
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
    on<HomeErrorDismissed>(_onErrorDismissed);
  }

  final ExpenseRepository expenseRepository;
  int _loadToken = 0;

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
    final expenseMonth = RupiahFormatter.formatYearMonth(event.expense.spentAt);
    if (expenseMonth != state.selectedMonth) {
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
    } catch (error) {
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
    emit(
      state.copyWith(
        selectedMonth: yearMonth,
        status: HomeStatus.loading,
        clearErrorMessage: true,
        clearActionError: true,
        clearLastFailedDelete: true,
      ),
    );
    try {
      final items = _sorted(await expenseRepository.fetchByMonth(yearMonth));
      if (token != _loadToken) return;
      emit(
        state.copyWith(
          selectedMonth: yearMonth,
          status: items.isEmpty ? HomeStatus.empty : HomeStatus.loaded,
          expenses: items,
          monthTotal: _sum(items),
        ),
      );
    } catch (error) {
      if (token != _loadToken) return;
      emit(
        state.copyWith(
          selectedMonth: yearMonth,
          status: HomeStatus.error,
          expenses: const [],
          monthTotal: 0,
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
