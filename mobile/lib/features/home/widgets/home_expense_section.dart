import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/features/home/bloc/home_state.dart';
import 'package:bonkuin/features/home/widgets/expense_group_list.dart';
import 'package:bonkuin/features/home/widgets/home_feedback_states.dart';
import 'package:bonkuin/features/home/widgets/monthly_report_card.dart';
import 'package:bonkuin/features/home/widgets/home_sync_status.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/monthly_report.dart';
import 'package:material_ui/material_ui.dart';

class HomeExpenseSection extends StatelessWidget {
  const HomeExpenseSection({
    super.key,
    required this.state,
    required this.onAdd,
    required this.onRetry,
    required this.onDelete,
    required this.onEdit,
  });

  final HomeState state;
  final VoidCallback onAdd;
  final VoidCallback onRetry;
  final ValueChanged<ExpenseModel> onDelete;
  final ValueChanged<ExpenseModel> onEdit;

  @override
  Widget build(BuildContext context) {
    final content = switch (state.status) {
      HomeStatus.initial || HomeStatus.loading => const HomeLoadingCard(),
      HomeStatus.empty => HomeEmptyCard(onTapAdd: onAdd),
      HomeStatus.error => HomeErrorCard(
        message: state.errorMessage ?? 'Terjadi gangguan.',
        onRetry: onRetry,
      ),
      HomeStatus.loaded => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.expenses.isNotEmpty) ...[
            MonthlyReportCard(summary: calculateMonthlyReport(state.expenses)),
            const SizedBox(height: AppSpacing.xl),
          ],
          ExpenseGroupList(
            expenses: state.expenses,
            onDeleteExpense: onDelete,
            onEditExpense: onEdit,
          ),
        ],
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.isStale || state.isRefreshing) ...[
          HomeSyncStatus(state: state, onRetry: onRetry),
          const SizedBox(height: AppSpacing.lg),
        ],
        content,
      ],
    );
  }
}
