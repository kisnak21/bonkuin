import 'package:bonkuin/features/home/bloc/home_state.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/expense_csv_formatter.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/widgets/export_file_actions.dart';
import 'package:material_ui/material_ui.dart';

class ExpenseCsvExportButton extends StatelessWidget {
  const ExpenseCsvExportButton({super.key, required this.state});

  final HomeState state;

  void _openExport(BuildContext context) {
    final expenses = List.of(state.expenses);
    final bytes = formatExpenseCsv(expenses);
    if (bytes.lengthInBytes > 10 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Data bulan ini terlalu besar untuk diekspor dari perangkat.',
          ),
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ekspor ${RupiahFormatter.formatMonthLabel(state.selectedMonth)}',
                style: AppTypography.ui(size: 20, weight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${expenses.length} transaksi · ${RupiahFormatter.format(expenses.fold<int>(0, (sum, item) => sum + item.amount))}',
                style: AppTypography.ui(size: 14),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                state.isStale || state.isRefreshing
                    ? 'Ekspor memakai data terakhir yang tampil di perangkat. Muat ulang Beranda jika perlu data server terbaru.'
                    : 'Ekspor mengikuti daftar transaksi saat panel ini dibuka.',
                style: AppTypography.ui(size: 13, color: AppColors.inkMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              ExportFileActions(
                fileName: 'bonkuin-pengeluaran-${state.selectedMonth}.csv',
                bytes: bytes,
                mimeType: 'text/csv',
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Tooltip(
    message: state.pendingDeletions.isNotEmpty
        ? 'Tunggu penghapusan selesai atau pilih Urungkan sebelum ekspor.'
        : 'Ekspor catatan bulan yang dipilih.',
    child: TextButton.icon(
      onPressed:
          state.status == HomeStatus.loaded &&
              state.expenses.isNotEmpty &&
              state.pendingDeletions.isEmpty
          ? () => _openExport(context)
          : null,
      icon: const Icon(Icons.file_download_outlined, size: 18),
      label: const Text('Ekspor CSV'),
    ),
  );
}
