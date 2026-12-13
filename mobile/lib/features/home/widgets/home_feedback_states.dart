import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:material_ui/material_ui.dart';

class HomeLoadingCard extends StatelessWidget {
  const HomeLoadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    return SketchSurface(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Row(
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation(AppColors.accentPressed),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Memuat catatan bulan ini...',
                  style: AppTypography.ui(size: 14, color: AppColors.inkMuted),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Koneksi pertama server mungkin butuh beberapa detik.',
                  style: AppTypography.sketchNote(
                    size: 13,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HomeEmptyCard extends StatelessWidget {
  const HomeEmptyCard({super.key, required this.onTapAdd});

  final VoidCallback onTapAdd;

  @override
  Widget build(BuildContext context) {
    return SketchSurface(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Belum ada catatan di bulan ini',
            style: AppTypography.ui(size: 15, weight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Mulai catat kopi, makan, atau split bill pertamamu di bulan ini.',
            style: AppTypography.ui(
              size: 13,
              color: AppColors.inkMuted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SketchPressable(
            onTap: onTapAdd,
            semanticLabel: 'Catat sekarang',
            child: SketchSurface(
              backgroundColor: AppColors.accent,
              offsetColor: AppColors.ink,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  child: Text(
                    'Catat sekarang',
                    style: AppTypography.ui(size: 13, weight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HomeErrorCard extends StatelessWidget {
  const HomeErrorCard({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SketchSurface(
      backgroundColor: AppColors.expenseSoft,
      borderColor: AppColors.expenseText,
      offsetColor: AppColors.sketchOffsetMuted,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Catatan gagal dimuat',
            style: AppTypography.ui(
              size: 15,
              weight: FontWeight.w700,
              color: AppColors.expenseBannerText,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            style: AppTypography.ui(size: 13, color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.lg),
          SketchPressable(
            onTap: onRetry,
            semanticLabel: 'Muat Ulang',
            child: SketchSurface(
              backgroundColor: AppColors.surface,
              offsetColor: AppColors.ink,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  child: Text(
                    'Muat Ulang',
                    style: AppTypography.ui(size: 13, weight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
