import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:material_ui/material_ui.dart';

class ParticipantChip extends StatelessWidget {
  const ParticipantChip({
    super.key,
    required this.name,
    required this.isMe,
    required this.canRemove,
    required this.onTap,
    required this.onRemove,
  });

  final String name;
  final bool isMe;
  final bool canRemove;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
      decoration: BoxDecoration(
        color: isMe ? AppColors.accent : AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(
          color: isMe ? AppColors.ink : AppColors.borderSubtle,
          width: isMe ? AppBorders.inkWidth : AppBorders.subtleWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SketchPressable(
              onTap: onTap,
              semanticLabel: isMe
                  ? '$name porsiku'
                  : 'Tandai $name sebagai porsiku',
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTouchTarget,
                ),
                child: Padding(
                  padding: EdgeInsets.only(
                    left: AppSpacing.md,
                    right: canRemove ? AppSpacing.sm : AppSpacing.md,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          isMe ? '$name (Porsiku)' : name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.ui(
                            size: 13,
                            weight: isMe ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (canRemove)
            Semantics(
              button: true,
              label: 'Hapus $name',
              child: IconButton(
                key: ValueKey('remove-participant-$name'),
                constraints: const BoxConstraints(
                  minWidth: 44,
                  minHeight: AppSpacing.minTouchTarget,
                ),
                padding: EdgeInsets.zero,
                tooltip: 'Hapus $name',
                onPressed: onRemove,
                icon: const Icon(Icons.close, size: 16, color: AppColors.ink),
              ),
            ),
        ],
      ),
    );
  }
}
