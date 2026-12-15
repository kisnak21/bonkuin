import 'package:bonkuin/features/home/bloc/home_state.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:material_ui/material_ui.dart';

class HomeSyncStatus extends StatelessWidget {
  const HomeSyncStatus({super.key, required this.state, required this.onRetry});
  final HomeState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final updated = state.lastUpdatedAt?.toLocal();
    final title = state.isRefreshing
        ? 'Memperbarui catatan...'
        : 'Pembaruan gagal. Menampilkan data terakhir.';
    return SketchSurface(
      backgroundColor: AppColors.accentSoft,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.ui(size: 13, weight: FontWeight.w600),
          ),
          if (updated != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Terakhir diperbarui ${RupiahFormatter.formatGroupDate(updated)}, '
              '${updated.hour.toString().padLeft(2, '0')}.${updated.minute.toString().padLeft(2, '0')}',
              style: AppTypography.ui(size: 12, color: AppColors.inkMuted),
            ),
          ],
          if (!state.isRefreshing)
            TextButton(onPressed: onRetry, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}
