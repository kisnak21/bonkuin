import 'package:bonkuin/data/models/split_bill_model.dart';
import 'package:bonkuin/features/split_bill/widgets/bill_item_controls.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class BillItemCard extends StatefulWidget {
  const BillItemCard({
    super.key,
    required this.index,
    required this.item,
    required this.allParticipants,
    required this.hasUnassignedWarning,
    required this.canRemove,
    required this.onUpdated,
    required this.onToggleParticipant,
    required this.onRemove,
  });

  final int index;
  final SplitBillItemInput item;
  final List<String> allParticipants;
  final bool hasUnassignedWarning;
  final bool canRemove;
  final void Function({String? name, int? price}) onUpdated;
  final ValueChanged<String> onToggleParticipant;
  final VoidCallback onRemove;

  @override
  State<BillItemCard> createState() => _BillItemCardState();
}

class _BillItemCardState extends State<BillItemCard> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item.name);
    _priceController = TextEditingController(
      text: widget.item.price > 0 ? '${widget.item.price}' : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SketchSurface(
      borderColor: widget.hasUnassignedWarning
          ? AppColors.expenseText
          : AppColors.ink,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Item ${widget.index + 1}',
                style: AppTypography.ui(size: 13, weight: FontWeight.w700),
              ),
              const Spacer(),
              if (widget.canRemove)
                IconButton(
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  tooltip: 'Hapus item',
                  onPressed: widget.onRemove,
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: AppColors.expenseText,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: ItemInlineField(
                  fieldKey: ValueKey('item-name-${widget.index}'),
                  controller: _nameController,
                  hint: 'Nama menu',
                  onChanged: (val) => widget.onUpdated(name: val),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: ItemInlineField(
                  fieldKey: ValueKey('item-price-${widget.index}'),
                  controller: _priceController,
                  hint: 'Harga Rp',
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(9),
                  ],
                  isNumeric: true,
                  onChanged: (val) {
                    final parsed =
                        int.tryParse(val.replaceAll(RegExp('[^0-9]'), '')) ?? 0;
                    widget.onUpdated(price: parsed);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final person in widget.allParticipants)
                ItemParticipantToggle(
                  toggleKey: ValueKey('item-toggle-${widget.item.id}-$person'),
                  name: person,
                  selected: widget.item.participants.contains(person),
                  onTap: () => widget.onToggleParticipant(person),
                ),
            ],
          ),
          if (widget.hasUnassignedWarning) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Pilih minimal 1 peserta untuk item ini.',
              style: AppTypography.ui(
                size: 12,
                weight: FontWeight.w600,
                color: AppColors.expenseText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
