import 'package:equatable/equatable.dart';

enum ExpenseCategory {
  makan('Makan'),
  ngopi('Ngopi'),
  transport('Transport'),
  lainnya('Lainnya');

  const ExpenseCategory(this.label);
  final String label;
}

enum ExpenseSource {
  manual('manual'),
  splitBill('split_bill');

  const ExpenseSource(this.apiValue);
  final String apiValue;
}

class ExpenseModel extends Equatable {
  const ExpenseModel({
    required this.id,
    required this.amount,
    required this.category,
    required this.spentAt,
    this.note,
    this.source = ExpenseSource.manual,
  });

  final int id;
  final int amount;
  final ExpenseCategory category;
  final String? note;
  final DateTime spentAt;
  final ExpenseSource source;

  @override
  List<Object?> get props => [id, amount, category, note, spentAt, source];
}
