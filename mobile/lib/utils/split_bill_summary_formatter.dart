import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/utils/split_calculator.dart';

String formatSplitBillSummary(String title, SplitCalcResult result) {
  final resolvedTitle = title.trim().isEmpty ? 'Split Bill' : title.trim();
  final text = StringBuffer(resolvedTitle)
    ..writeln()
    ..writeln('Subtotal item: ${RupiahFormatter.format(result.itemsSubtotal)}')
    ..writeln('Pajak: ${RupiahFormatter.format(result.totalTax)}')
    ..writeln('Ongkir: ${RupiahFormatter.format(result.deliveryFee)}')
    ..writeln('Total: ${RupiahFormatter.format(result.grandTotal)}');
  for (final person in result.perPerson) {
    text
      ..writeln()
      ..writeln('${person.name}: ${RupiahFormatter.format(person.total)}')
      ..writeln(
        '  Item ${RupiahFormatter.format(person.subtotal)}, '
        'pajak ${RupiahFormatter.format(person.taxShare)}, '
        'ongkir ${RupiahFormatter.format(person.deliveryShare)}',
      );
  }
  return text.toString().trimRight();
}
