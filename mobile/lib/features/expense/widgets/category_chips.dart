import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:material_ui/material_ui.dart';

class CategoryChips extends StatelessWidget {
  const CategoryChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ExpenseCategory selected;
  final ValueChanged<ExpenseCategory> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < ExpenseCategory.values.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            _buildChip(ExpenseCategory.values[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildChip(ExpenseCategory category) {
    final isActive = category == selected;
    return SketchPressable(
      onTap: () => onSelected(category),
      semanticLabel: 'Kategori ${category.label}',
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? AppColors.accent : AppColors.background,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(
            color: isActive ? AppColors.ink : AppColors.borderSubtle,
            width: isActive ? AppBorders.inkWidth : AppBorders.subtleWidth,
          ),
        ),
        child: Text(
          category.label,
          style: AppTypography.ui(
            size: 13,
            weight: isActive ? FontWeight.w700 : FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }
}
