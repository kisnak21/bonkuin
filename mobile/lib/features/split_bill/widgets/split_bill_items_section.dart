import 'package:bonkuin/data/models/split_bill_model.dart';
import 'package:bonkuin/features/split_bill/widgets/bill_item_card.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:material_ui/material_ui.dart';

class SplitBillItemsSection extends StatelessWidget {
  const SplitBillItemsSection({
    super.key,
    required this.items,
    required this.participants,
    required this.unassignedItemIds,
    required this.onAddItem,
    required this.onUpdateItem,
    required this.onToggleParticipant,
    required this.onRemoveItem,
  });

  final List<SplitBillItemInput> items;
  final List<String> participants;
  final Set<String> unassignedItemIds;
  final VoidCallback onAddItem;
  final void Function(String id, {String? name, int? price}) onUpdateItem;
  final void Function(String itemId, String person) onToggleParticipant;
  final ValueChanged<String> onRemoveItem;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          BillItemCard(
            key: ValueKey('item-card-${items[i].id}'),
            index: i,
            item: items[i],
            allParticipants: participants,
            hasUnassignedWarning: unassignedItemIds.contains(items[i].id),
            canRemove: items.length > 1,
            onUpdated: ({name, price}) =>
                onUpdateItem(items[i].id, name: name, price: price),
            onToggleParticipant: (person) =>
                onToggleParticipant(items[i].id, person),
            onRemove: () => onRemoveItem(items[i].id),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        SketchPressable(
          onTap: onAddItem,
          semanticLabel: 'Tambah item tagihan',
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: AppColors.ink,
                width: AppBorders.inkWidth,
              ),
            ),
            child: Text(
              '+ Tambah item',
              style: AppTypography.ui(size: 14, weight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}
