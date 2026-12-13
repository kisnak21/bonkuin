import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:material_ui/material_ui.dart';

class AmountDisplay extends StatelessWidget {
  const AmountDisplay({super.key, required this.amount});

  final int amount;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'tulis nominal',
          style: AppTypography.sketchNote(size: 16, color: AppColors.inkMuted),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          RupiahFormatter.format(amount),
          style: AppTypography.amountStyle(
            size: 34,
            weight: FontWeight.w800,
            color: amount > 0 ? AppColors.ink : AppColors.inkMuted,
          ),
        ),
      ],
    );
  }
}
