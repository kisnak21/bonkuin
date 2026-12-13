import 'package:bonkuin/features/split_bill/widgets/participant_chip.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:material_ui/material_ui.dart';

class ParticipantSection extends StatefulWidget {
  const ParticipantSection({
    super.key,
    required this.participants,
    required this.myName,
    required this.onSelectMyName,
    required this.onAddParticipant,
    required this.onRemoveParticipant,
  });

  final List<String> participants;
  final String myName;
  final ValueChanged<String> onSelectMyName;
  final ValueChanged<String> onAddParticipant;
  final ValueChanged<String> onRemoveParticipant;

  @override
  State<ParticipantSection> createState() => _ParticipantSectionState();
}

class _ParticipantSectionState extends State<ParticipantSection> {
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _add() {
    final text = _nameController.text.trim();
    if (text.isEmpty) return;
    widget.onAddParticipant(text);
    _nameController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return SketchSurface(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'teman ikut patungan',
            style: AppTypography.sketchNote(size: 16, color: AppColors.inkMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Ketuk nama untuk menandai porsi Anda sendiri.',
            style: AppTypography.ui(size: 12, color: AppColors.inkMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final name in widget.participants)
                ParticipantChip(
                  name: name,
                  isMe: name == widget.myName,
                  canRemove: widget.participants.length > 1,
                  onTap: () => widget.onSelectMyName(name),
                  onRemove: () => widget.onRemoveParticipant(name),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: TextField(
                    controller: _nameController,
                    onSubmitted: (_) => _add(),
                    style: AppTypography.ui(size: 14),
                    decoration: InputDecoration(
                      hintText: 'Tambah nama teman',
                      hintStyle: AppTypography.ui(
                        size: 13,
                        color: AppColors.inkMuted,
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.md,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SketchPressable(
                onTap: _add,
                semanticLabel: 'Tambah teman',
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 72,
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    border: Border.all(color: AppColors.ink),
                  ),
                  child: Text(
                    'Tambah',
                    style: AppTypography.ui(size: 13, weight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
