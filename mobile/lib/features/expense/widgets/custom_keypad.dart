import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:material_ui/material_ui.dart';

class CustomKeypad extends StatelessWidget {
  const CustomKeypad({
    super.key,
    required this.onDigit,
    required this.onTripleZero,
    required this.onBackspace,
    required this.onClear,
  });

  final ValueChanged<int> onDigit;
  final VoidCallback onTripleZero;
  final VoidCallback onBackspace;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final rows = <List<Widget>>[
      [1, 2, 3].map(_digitKey).toList(),
      [4, 5, 6].map(_digitKey).toList(),
      [7, 8, 9].map(_digitKey).toList(),
      [
        _KeypadCell(
          label: '000',
          semanticLabel: 'Tambah tiga nol',
          onTap: onTripleZero,
        ),
        _digitKey(0),
        _KeypadCell(
          label: 'Hapus',
          semanticLabel: 'Hapus satu digit',
          onLongPressHint: 'Bersihkan nominal',
          onTap: onBackspace,
          onLongPress: onClear,
          isAction: true,
        ),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          Row(
            children: [
              for (var c = 0; c < rows[r].length; c++) ...[
                Expanded(child: rows[r][c]),
                if (c < rows[r].length - 1) const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
          if (r < rows.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Tahan Hapus untuk bersihkan semua',
          textAlign: TextAlign.right,
          style: AppTypography.ui(size: 11, color: AppColors.inkMuted),
        ),
      ],
    );
  }

  Widget _digitKey(int digit) {
    return _KeypadCell(
      label: '$digit',
      semanticLabel: 'Angka $digit',
      onTap: () => onDigit(digit),
    );
  }
}

class _KeypadCell extends StatelessWidget {
  const _KeypadCell({
    required this.label,
    required this.semanticLabel,
    required this.onTap,
    this.onLongPress,
    this.onLongPressHint,
    this.isAction = false,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String? onLongPressHint;
  final bool isAction;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      onLongPress: onLongPress,
      onLongPressHint: onLongPressHint,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: SketchPressable(
          onTap: onTap,
          semanticLabel: semanticLabel,
          builder: (context, isPressed) => Container(
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isPressed ? AppColors.accentSoft : AppColors.background,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(
                color: isPressed ? AppColors.ink : AppColors.borderSubtle,
              ),
            ),
            child: Text(
              label,
              style: isAction
                  ? AppTypography.ui(size: 13, weight: FontWeight.w700)
                  : AppTypography.amountStyle(size: 17, weight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }
}
