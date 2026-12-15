import 'package:bonkuin/theme/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

class SplitTopBar extends StatelessWidget {
  const SplitTopBar({
    super.key,
    required this.onBack,
    this.title = 'split bill',
  });

  final VoidCallback onBack;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          IconButton(
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTouchTarget,
              minHeight: AppSpacing.minTouchTarget,
            ),
            tooltip: 'Kembali',
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back, color: AppColors.ink),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.sketchNote(size: 26, color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}
