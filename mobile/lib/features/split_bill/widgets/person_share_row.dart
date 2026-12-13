import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/utils/split_calculator.dart';
import 'package:material_ui/material_ui.dart';

class PersonShareRow extends StatelessWidget {
  const PersonShareRow({super.key, required this.share, required this.isMe});

  final SplitPersonShare share;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final detail =
        'Item ${RupiahFormatter.format(share.subtotal, withPrefix: false)} · '
        'Pajak ${RupiahFormatter.format(share.taxShare, withPrefix: false)} · '
        'Ongkir ${RupiahFormatter.format(share.deliveryShare, withPrefix: false)}';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMe ? '${share.name} (Porsiku)' : share.name,
                  style: AppTypography.ui(
                    size: 14,
                    weight: isMe ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                Text(
                  detail,
                  style: AppTypography.amountStyle(
                    size: 11,
                    weight: FontWeight.w500,
                    color: AppColors.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            RupiahFormatter.format(share.total),
            style: AppTypography.amountStyle(size: 14, weight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
