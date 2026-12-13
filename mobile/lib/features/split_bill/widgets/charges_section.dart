import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_surface.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class ChargesSection extends StatelessWidget {
  const ChargesSection({
    super.key,
    required this.taxController,
    required this.deliveryController,
    required this.onTaxChanged,
    required this.onDeliveryChanged,
  });

  final TextEditingController taxController;
  final TextEditingController deliveryController;
  final ValueChanged<double> onTaxChanged;
  final ValueChanged<int> onDeliveryChanged;

  void _handleTaxInput(String val) {
    final normalized = val.replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null || !parsed.isFinite || parsed < 0) {
      onTaxChanged(0);
      return;
    }
    if (parsed > 100) {
      taxController.value = const TextEditingValue(
        text: '100',
        selection: TextSelection.collapsed(offset: 3),
      );
      onTaxChanged(100);
      return;
    }
    onTaxChanged(parsed);
  }

  @override
  Widget build(BuildContext context) {
    return SketchSurface(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Expanded(
            child: _ChargeField(
              fieldKey: const ValueKey('tax-percent-field'),
              label: 'Pajak (%)',
              hint: '0',
              controller: taxController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                LengthLimitingTextInputFormatter(6),
              ],
              onChanged: _handleTaxInput,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _ChargeField(
              fieldKey: const ValueKey('delivery-fee-field'),
              label: 'Ongkir (Rp)',
              hint: '0',
              controller: deliveryController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(9),
              ],
              onChanged: (val) {
                onDeliveryChanged(int.tryParse(val) ?? 0);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ChargeField extends StatelessWidget {
  const _ChargeField({
    required this.fieldKey,
    required this.label,
    required this.hint,
    required this.controller,
    required this.keyboardType,
    required this.inputFormatters,
    required this.onChanged,
  });

  final Key fieldKey;
  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final List<TextInputFormatter> inputFormatters;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.ui(size: 13, weight: FontWeight.w600),
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: TextField(
            key: fieldKey,
            controller: controller,
            keyboardType: keyboardType,
            inputFormatters: inputFormatters,
            onChanged: onChanged,
            style: AppTypography.amountStyle(size: 15, weight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppTypography.amountStyle(
                size: 15,
                weight: FontWeight.w400,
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
      ],
    );
  }
}
