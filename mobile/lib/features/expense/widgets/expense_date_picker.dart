import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:material_ui/material_ui.dart';

class ExpenseDatePicker extends StatelessWidget {
  const ExpenseDatePicker({super.key, this.selected, required this.onSelected});

  final DateTime? selected;
  final ValueChanged<DateTime> onSelected;

  Future<void> _pickDate(BuildContext context) async {
    final date = await showDatePicker(
      context: context,
      initialDate: selected ?? DateTime.now(),
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
      helpText: 'Tanggal pengeluaran',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (date != null) onSelected(date);
  }

  @override
  Widget build(BuildContext context) {
    final label = selected == null
        ? 'Hari ini'
        : RupiahFormatter.formatGroupDate(selected!);
    return TextButton.icon(
      key: const ValueKey('expense-date-picker'),
      onPressed: () => _pickDate(context),
      icon: const Icon(Icons.calendar_today_outlined, size: 18),
      label: Text('Tanggal · $label', style: AppTypography.ui(size: 13)),
    );
  }
}
