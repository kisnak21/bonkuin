import 'package:bonkuin/features/split_bill/widgets/person_share_row.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/theme/sketch_painters.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/utils/split_calculator.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:material_ui/material_ui.dart';

class ShareSummaryCard extends StatelessWidget {
  const ShareSummaryCard({
    super.key,
    required this.result,
    this.myName = '',
    this.saveMyShare = false,
    this.onSaveMyShareChanged,
  });

  final SplitCalcResult result;
  final String myName;
  final bool saveMyShare;
  final ValueChanged<bool>? onSaveMyShareChanged;

  @override
  Widget build(BuildContext context) {
    final showBadge = result.isComplete && result.itemsSubtotal > 0;
    return SketchSurface(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'rincian bon',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.sketchNote(
                    size: 16,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
              if (showBadge) ...[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.positiveFill,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: AppColors.ink),
                  ),
                  child: Text(
                    'Total pas',
                    style: AppTypography.ui(size: 11, weight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (result.perPerson.isEmpty)
            Text(
              'Tambahkan harga menu untuk melihat pembagian.',
              style: AppTypography.ui(size: 13, color: AppColors.inkMuted),
            )
          else
            for (final share in result.perPerson)
              PersonShareRow(share: share, isMe: share.name == myName),
          const ReceiptPerforationDivider(verticalPadding: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Grand total',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.ui(size: 14, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                RupiahFormatter.format(result.grandTotal),
                style: AppTypography.amountStyle(
                  size: 17,
                  weight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (onSaveMyShareChanged != null) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Simpan porsiku ke pengeluaran',
                    style: AppTypography.ui(size: 13, weight: FontWeight.w600),
                  ),
                ),
                Switch(
                  key: const ValueKey('save-my-share-switch'),
                  value: saveMyShare,
                  activeTrackColor: AppColors.accent,
                  activeThumbColor: AppColors.ink,
                  onChanged: onSaveMyShareChanged,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
