import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/data/repositories/split_bill_repository.dart';
import 'package:bonkuin/features/auth/bloc/auth_bloc.dart';
import 'package:bonkuin/features/auth/bloc/auth_event.dart';
import 'package:bonkuin/features/expense/add_expense_sheet.dart';
import 'package:bonkuin/features/home/bloc/home_bloc.dart';
import 'package:bonkuin/features/home/bloc/home_event.dart';
import 'package:bonkuin/features/home/bloc/home_state.dart';
import 'package:bonkuin/features/home/widgets/expense_group_list.dart';
import 'package:bonkuin/features/home/widgets/home_feedback_states.dart';
import 'package:bonkuin/features/home/widgets/home_top_bar.dart';
import 'package:bonkuin/features/home/widgets/logout_dialog.dart';
import 'package:bonkuin/features/home/widgets/monthly_report_card.dart';
import 'package:bonkuin/features/home/widgets/monthly_summary_header.dart';
import 'package:bonkuin/features/home/widgets/quick_action_row.dart';
import 'package:bonkuin/features/split_bill/split_bill_screen.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/monthly_report.dart';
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
  });

  final ExpenseRepository expenseRepository;
  final VoidCallback? onTapAdd;
  final VoidCallback? onTapSplitBill;

  Future<void> _openAddExpense(BuildContext context) async {
    final bloc = context.read<HomeBloc>();
    final created = await AddExpenseSheet.show(
      context,
      repository: expenseRepository,
    );
    if (created != null) {
      bloc.add(HomeExpenseAdded(created));
    }
  }

  Future<void> _openSplitBill(BuildContext context) async {
    final bloc = context.read<HomeBloc>();
    final splitRepo = context.read<SplitBillRepository>();
    final didSaveExpense = await SplitBillScreen.push(
      context,
      repository: splitRepo,
    );
    if (didSaveExpense) {
      bloc.add(HomeMonthChanged(RupiahFormatter.formatYearMonth(DateTime.now())));
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final authBloc = context.read<AuthBloc>();
    if (await showLogoutConfirmationDialog(context)) {
      authBloc.add(const AuthLogoutRequested());
    }
  }

  Future<void> _refreshHome(BuildContext context) async {
    final bloc = context.read<HomeBloc>();
    final nextSettled = bloc.stream.firstWhere(
      (s) => s.status != HomeStatus.loading && s.status != HomeStatus.initial,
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
      body: SafeArea(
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
                  onLogout: () => _confirmLogout(context),
                ),
                const SizedBox(height: AppSpacing.xl),
                MonthlySummaryHeader(monthTotal: state.monthTotal),
                const SizedBox(height: AppSpacing.lg),
                QuickActionRow(
                  onTapAdd: handleAdd,
                  onTapSplitBill:
                      onTapSplitBill ?? () => _openSplitBill(context),
                ),
                if (state.actionError != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  SketchErrorBanner(
                    message: state.actionError!,
                    onRetry: state.lastFailedDelete == null
                        ? null
                        : () => bloc.add(
                            HomeExpenseDeleted(state.lastFailedDelete!),
                          ),
                    onDismiss: () => bloc.add(const HomeErrorDismissed()),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                switch (state.status) {
                  HomeStatus.initial || HomeStatus.loading =>
                    const HomeLoadingCard(),
                  HomeStatus.empty => HomeEmptyCard(onTapAdd: handleAdd),
                  HomeStatus.error => HomeErrorCard(
                      message: state.errorMessage ?? 'Terjadi gangguan.',
                      onRetry: () => bloc.add(const HomeRefreshed()),
                    ),
                  HomeStatus.loaded => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (state.expenses.isNotEmpty) ...[
                          MonthlyReportCard(
                            summary: calculateMonthlyReport(state.expenses),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                        ],
                        ExpenseGroupList(
                          expenses: state.expenses,
                          onDeleteExpense: (expense) =>
                              bloc.add(HomeExpenseDeleted(expense)),
                        ),
                      ],
                    ),
                },
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
