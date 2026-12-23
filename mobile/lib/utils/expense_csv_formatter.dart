import 'dart:convert';
import 'dart:typed_data';

import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';

Uint8List formatExpenseCsv(List<ExpenseModel> expenses) {
  final ordered = [...expenses]
    ..sort((a, b) {
      final date = a.spentAt.compareTo(b.spentAt);
      return date == 0 ? a.id.compareTo(b.id) : date;
    });
  final rows = <List<String>>[
    ['id', 'tanggal', 'kategori', 'catatan', 'nominal_rupiah', 'sumber'],
    for (final expense in ordered)
      [
        '${expense.id}',
        RupiahFormatter.formatApiDate(expense.spentAt),
        expense.category.label,
        _spreadsheetText(expense.note ?? ''),
        '${expense.amount}',
        expense.source.apiValue,
      ],
  ];
  final csv = rows.map((row) => row.map(_quote).join(',')).join('\r\n');
  // A UTF-8 BOM preserves Indonesian text when opened directly in Excel.
  return Uint8List.fromList(utf8.encode('\uFEFF$csv\r\n'));
}

String _quote(String value) => '"${value.replaceAll('"', '""')}"';

String _spreadsheetText(String value) {
  // Quoting CSV alone does not stop spreadsheet formulas in user notes.
  if (RegExp(r'^[\s\uFEFF]*[=+\-@]').hasMatch(value) ||
      value.startsWith('\t') ||
      value.startsWith('\r') ||
      value.startsWith('\n')) {
    return "'$value";
  }
  return value;
}
