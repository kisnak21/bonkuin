import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/theme/sketch_painters.dart';
import 'package:bonkuin/widgets/sketch_receipt_mark.dart';
import 'package:material_ui/material_ui.dart';

class LoginBrandHeader extends StatelessWidget {
  const LoginBrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const SketchReceiptMark(size: 32),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'bonkuin',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.sketchNote(size: 32, color: AppColors.ink),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        CustomPaint(
          painter: const HighlighterUnderlinePainter(strokeWidth: 8),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Masuk ke catatanmu',
              style: AppTypography.ui(
                size: 24,
                weight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Catat pengeluaran harian dalam hitungan detik dan hitung split bill bareng teman.',
          style: AppTypography.ui(
            size: 14,
            color: AppColors.inkMuted,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}
