import 'package:bonkuin/data/models/expense_model.dart';
import 'package:equatable/equatable.dart';

sealed class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

final class HomeStarted extends HomeEvent {
  const HomeStarted({this.initialMonth});

  final String? initialMonth;

  @override
  List<Object?> get props => [initialMonth];
}

final class HomeMonthChanged extends HomeEvent {
  const HomeMonthChanged(this.yearMonth);

  final String yearMonth;

  @override
  List<Object?> get props => [yearMonth];
}

final class HomeRefreshed extends HomeEvent {
  const HomeRefreshed();
}

final class HomeExpenseAdded extends HomeEvent {
  const HomeExpenseAdded(this.expense, {this.previousExpense});

  final ExpenseModel expense;
  final ExpenseModel? previousExpense;

  @override
  List<Object?> get props => [expense, previousExpense];
}

final class HomeExpenseDeleted extends HomeEvent {
  const HomeExpenseDeleted(this.expense);

  final ExpenseModel expense;

  @override
  List<Object?> get props => [expense];
}

final class HomeExpenseDeletionRequested extends HomeEvent {
  const HomeExpenseDeletionRequested(this.expense);
  final ExpenseModel expense;

  @override
  List<Object?> get props => [expense];
}

final class HomeExpenseDeletionUndone extends HomeEvent {
  const HomeExpenseDeletionUndone(this.id);
  final int id;

  @override
  List<Object?> get props => [id];
}

final class HomeErrorDismissed extends HomeEvent {
  const HomeErrorDismissed();
}
