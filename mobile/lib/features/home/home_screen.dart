import 'dart:async';

import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/data/repositories/split_bill_repository.dart';
import 'package:bonkuin/features/auth/bloc/auth_bloc.dart';
import 'package:bonkuin/features/auth/bloc/auth_event.dart';
import 'package:bonkuin/features/expense/add_expense_sheet.dart';
import 'package:bonkuin/features/home/bloc/home_bloc.dart';
import 'package:bonkuin/features/home/bloc/home_event.dart';
import 'package:bonkuin/features/home/bloc/home_state.dart';
import 'package:bonkuin/features/home/widgets/expense_csv_export_button.dart';
import 'package:bonkuin/features/home/widgets/expense_deletion_dialog.dart';
import 'package:bonkuin/features/home/widgets/expense_deletion_feedback.dart';
import 'package:bonkuin/features/home/widgets/home_expense_section.dart';
import 'package:bonkuin/features/home/widgets/home_top_bar.dart';
import 'package:bonkuin/features/home/widgets/logout_dialog.dart';
import 'package:bonkuin/features/home/widgets/monthly_summary_header.dart';
import 'package:bonkuin/features/home/widgets/quick_action_row.dart';
import 'package:bonkuin/features/split_bill/split_bill_history_screen.dart';
import 'package:bonkuin/features/split_bill/split_bill_screen.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/widgets/sketch_error_banner.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.expenseRepository,
    this.onTapAdd,
    this.onTapSplitBill,
    this.onLock,
    this.showLogoutAction = true,
  });

  final ExpenseRepository expenseRepository;
  final VoidCallback? onTapAdd;
  final VoidCallback? onTapSplitBill;
  final VoidCallback? onLock;
  final bool showLogoutAction;

  Future<void> _openAddExpense(
    BuildContext context, {
    ExpenseModel? expense,
  }) async {
    final bloc = context.read<HomeBloc>();
    final created = await AddExpenseSheet.show(
      context,
      repository: expenseRepository,
      expense: expense,
      userDataStorage: bloc.userDataStorage,
    );
    if (created != null && !bloc.isClosed) {
      bloc.add(HomeExpenseAdded(created, previousExpense: expense));
    }
  }

  Future<void> _openSplitBill(BuildContext context) async {
    final bloc = context.read<HomeBloc>();
    final splitRepo = context.read<SplitBillRepository>();
    final didSaveExpense = await SplitBillScreen.push(
      context,
      repository: splitRepo,
      userDataStorage: bloc.userDataStorage,
    );
    if (didSaveExpense) {
      bloc.add(
        HomeMonthChanged(RupiahFormatter.formatYearMonth(DateTime.now())),
      );
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    if (onLock != null) {
      final homeBloc = context.read<HomeBloc>();
      onLock!();
      unawaited(homeBloc.flushPendingDeletions());
      return;
    }
    final authBloc = context.read<AuthBloc>();
    final homeBloc = context.read<HomeBloc>();
    if (await showLogoutConfirmationDialog(context)) {
      await homeBloc.flushPendingDeletions();
      authBloc.add(const AuthLogoutRequested());
    }
  }

  Future<void> _retryExpenseDeletion(
    BuildContext context,
    ExpenseModel expense,
  ) async {
    final bloc = context.read<HomeBloc>();
    final confirmed = await showExpenseDeletionConfirmationDialog(
      context,
      expense,
    );
    if (!confirmed ||
        !context.mounted ||
        bloc.isClosed ||
        bloc.state.lastFailedDelete != expense) {
      return;
    }
    bloc.add(HomeExpenseDeletionRequested(expense));
  }

  Future<void> _refreshHome(BuildContext context) async {
    final bloc = context.read<HomeBloc>();
    final nextSettled = bloc.stream.firstWhere(
      (s) =>
          !s.isRefreshing &&
          s.status != HomeStatus.loading &&
          s.status != HomeStatus.initial,
    );
    bloc.add(const HomeRefreshed());
    try {
      await nextSettled;
    } on StateError {
      // Bloc closed before refresh completed.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ExpenseDeletionFeedback(
        child: SafeArea(
          child: BlocBuilder<HomeBloc, HomeState>(
            builder: (context, state) {
              final bloc = context.read<HomeBloc>();
              void handleAdd() =>
                  onTapAdd != null ? onTapAdd!() : _openAddExpense(context);

              return RefreshIndicator(
                color: AppColors.accentPressed,
                backgroundColor: AppColors.surface,
                onRefresh: () => _refreshHome(context),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  children: [
                    HomeTopBar(
                      selectedMonth: state.selectedMonth,
                      onPreviousMonth: () => bloc.add(
                        HomeMonthChanged(
                          RupiahFormatter.shiftMonth(state.selectedMonth, -1),
                        ),
                      ),
                      onNextMonth: () => bloc.add(
                        HomeMonthChanged(
                          RupiahFormatter.shiftMonth(state.selectedMonth, 1),
                        ),
                      ),
                      onLogout: showLogoutAction
                          ? () => _confirmLogout(context)
                          : null,
                      lockAction: onLock != null,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      'Welcome!',
                      style: AppTypography.ui(
                        size: 22,
                        weight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Jangan lupa catat pengeluaran hari ini, biar tahu uangmu habis ke mana.',
                      style: AppTypography.ui(
                        size: 14,
                        color: AppColors.inkMuted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    MonthlySummaryHeader(monthTotal: state.monthTotal),
                    const SizedBox(height: AppSpacing.lg),
                    QuickActionRow(
                      onTapAdd: handleAdd,
                      onTapSplitBill:
                          onTapSplitBill ?? () => _openSplitBill(context),
                    ),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        ExpenseCsvExportButton(state: state),
                        TextButton.icon(
                          onPressed: () => SplitBillHistoryScreen.push(
                            context,
                            repository: context.read<SplitBillRepository>(),
                          ),
                          icon: const Icon(Icons.history, size: 18),
                          label: const Text('Riwayat split bill'),
                        ),
                      ],
                    ),
                    if (state.actionError != null) ...[
                      const SizedBox(height: AppSpacing.lg),
                      SketchErrorBanner(
                        message: state.actionError!,
                        onRetry: state.lastFailedDelete == null
                            ? null
                            : () => _retryExpenseDeletion(
                                context,
                                state.lastFailedDelete!,
                              ),
                        onDismiss: () => bloc.add(const HomeErrorDismissed()),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    HomeExpenseSection(
                      state: state,
                      onAdd: handleAdd,
                      onRetry: () => bloc.add(const HomeRefreshed()),
                      onDelete: (expense) =>
                          bloc.add(HomeExpenseDeletionRequested(expense)),
                      onEdit: (expense) =>
                          _openAddExpense(context, expense: expense),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
