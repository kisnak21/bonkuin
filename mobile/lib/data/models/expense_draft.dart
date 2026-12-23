import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:equatable/equatable.dart';

class ExpenseDraftInput extends Equatable {
  const ExpenseDraftInput({
    required this.amount,
    required this.category,
    required this.note,
    this.spentAt,
  });

  final int amount;
  final ExpenseCategory category;
  final String note;
  final DateTime? spentAt;

  factory ExpenseDraftInput.fromJson(Map<String, dynamic> json) {
    final amount = json['amount'] as int;
    final category = json['category'] as String;
    final note = json['note'] as String;
    if (amount < 0 ||
        amount > 999999999 ||
        note.length > 80 ||
        !ExpenseCategory.values.any((value) => value.label == category)) {
      throw const FormatException('Invalid expense draft');
    }
    return ExpenseDraftInput(
      amount: amount,
      category: ExpenseCategory.fromApiValue(category),
      note: note,
      spentAt: json['spent_at'] == null
          ? null
          : RupiahFormatter.parseApiDate(json['spent_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'amount': amount,
    'category': category.label,
    'note': note,
    'spent_at': spentAt == null
        ? null
        : RupiahFormatter.formatApiDate(spentAt!),
  };

  @override
  List<Object?> get props => [amount, category, note, spentAt];
}

class ExpenseDraft {
  const ExpenseDraft({
    required this.input,
    this.pendingInput,
    this.idempotencyKey,
  });

  final ExpenseDraftInput input;
  final ExpenseDraftInput? pendingInput;
  final String? idempotencyKey;

  factory ExpenseDraft.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1) {
      throw const FormatException('Invalid expense draft version');
    }
    final pending = json['pending_input'] as Map<String, dynamic>?;
    final key = json['idempotency_key'] as String?;
    final pendingInput = pending == null
        ? null
        : ExpenseDraftInput.fromJson(pending);
    if ((pendingInput == null) != (key == null) ||
        (pendingInput != null &&
            (pendingInput.spentAt == null || pendingInput.amount <= 0)) ||
        (key != null && !RegExp(r'^[A-Za-z0-9._:-]{1,128}$').hasMatch(key))) {
      throw const FormatException('Invalid pending expense');
    }
    return ExpenseDraft(
      input: ExpenseDraftInput.fromJson(json['input'] as Map<String, dynamic>),
      pendingInput: pendingInput,
      idempotencyKey: key,
    );
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'input': input.toJson(),
    'pending_input': pendingInput?.toJson(),
    'idempotency_key': idempotencyKey,
  };
}
