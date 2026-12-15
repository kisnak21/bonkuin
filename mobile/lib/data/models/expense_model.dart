import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:equatable/equatable.dart';

enum ExpenseCategory {
  makan('Makan'),
  ngopi('Ngopi'),
  transport('Transport'),
  lainnya('Lainnya');

  const ExpenseCategory(this.label);
  final String label;

  static ExpenseCategory fromApiValue(String? value) {
    final normalized = value?.trim().toLowerCase();
    for (final category in ExpenseCategory.values) {
      if (category.label.toLowerCase() == normalized) {
        return category;
      }
    }
    return ExpenseCategory.lainnya;
  }
}

enum ExpenseSource {
  manual('manual'),
  splitBill('split_bill');

  const ExpenseSource(this.apiValue);
  final String apiValue;

  static ExpenseSource fromApiValue(String? value) {
    final normalized = value?.trim().toLowerCase();
    if (normalized == ExpenseSource.splitBill.apiValue) {
      return ExpenseSource.splitBill;
    }
    return ExpenseSource.manual;
  }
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

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: (json['id'] as num).toInt(),
      amount: (json['amount'] as num).toInt(),
      category: ExpenseCategory.fromApiValue(json['category'] as String?),
      note: json['note'] as String?,
      spentAt: RupiahFormatter.parseApiDate(json['spent_at'] as String),
      source: ExpenseSource.fromApiValue(json['source'] as String?),
    );
  }

  static Map<String, dynamic> createPayload({
    required int amount,
    required ExpenseCategory category,
    String? note,
    required DateTime spentAt,
  }) {
    final trimmed = note?.trim();
    return {
      'amount': amount,
      'category': category.label,
      'note': (trimmed == null || trimmed.isEmpty) ? null : trimmed,
      'spent_at': RupiahFormatter.formatApiDate(spentAt),
    };
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    ...createPayload(
      amount: amount,
      category: category,
      note: note,
      spentAt: spentAt,
    ),
    'source': source.apiValue,
  };

  @override
  List<Object?> get props => [id, amount, category, note, spentAt, source];
}
