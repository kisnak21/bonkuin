import 'package:bonkuin/data/models/expense_model.dart';
import 'package:equatable/equatable.dart';

enum HomeStatus { initial, loading, loaded, empty, error }

class HomeState extends Equatable {
  const HomeState({
    required this.selectedMonth,
    this.status = HomeStatus.initial,
    this.expenses = const [],
    this.monthTotal = 0,
    this.errorMessage,
    this.actionError,
    this.lastFailedDelete,
    this.pendingDeletions = const [],
    this.isRefreshing = false,
    this.isStale = false,
    this.lastUpdatedAt,
  });

  final String selectedMonth;
  final HomeStatus status;
  final List<ExpenseModel> expenses;
  final int monthTotal;
  final String? errorMessage;
  final String? actionError;
  final ExpenseModel? lastFailedDelete;
  final List<ExpenseModel> pendingDeletions;
  final bool isRefreshing;
  final bool isStale;
  final DateTime? lastUpdatedAt;

  HomeState copyWith({
    String? selectedMonth,
    HomeStatus? status,
    List<ExpenseModel>? expenses,
    int? monthTotal,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? actionError,
    bool clearActionError = false,
    ExpenseModel? lastFailedDelete,
    bool clearLastFailedDelete = false,
    List<ExpenseModel>? pendingDeletions,
    bool? isRefreshing,
    bool? isStale,
    DateTime? lastUpdatedAt,
    bool clearLastUpdatedAt = false,
  }) {
    return HomeState(
      selectedMonth: selectedMonth ?? this.selectedMonth,
      status: status ?? this.status,
      expenses: expenses ?? this.expenses,
      monthTotal: monthTotal ?? this.monthTotal,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      actionError: clearActionError ? null : (actionError ?? this.actionError),
      lastFailedDelete: clearLastFailedDelete
          ? null
          : (lastFailedDelete ?? this.lastFailedDelete),
      pendingDeletions: pendingDeletions ?? this.pendingDeletions,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isStale: isStale ?? this.isStale,
      lastUpdatedAt: clearLastUpdatedAt
          ? null
          : lastUpdatedAt ?? this.lastUpdatedAt,
    );
  }

  @override
  List<Object?> get props => [
    selectedMonth,
    status,
    expenses,
    monthTotal,
    errorMessage,
    actionError,
    lastFailedDelete,
    pendingDeletions,
    isRefreshing,
    isStale,
    lastUpdatedAt,
  ];
}
