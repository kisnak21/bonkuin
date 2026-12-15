import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/models/split_bill_model.dart';

class SplitBillDraft {
  const SplitBillDraft({
    required this.input,
    required this.participants,
    this.pendingInput,
    this.idempotencyKey,
    this.spentAt,
  });

  final SaveSplitBillInput input;
  final List<String> participants;
  final SaveSplitBillInput? pendingInput;
  final String? idempotencyKey;
  final DateTime? spentAt;

  factory SplitBillDraft.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1) {
      throw const FormatException('Unsupported draft version');
    }
    final input = _readInput(json['input'] as Map<String, dynamic>);
    final participants = (json['participants'] as List<dynamic>).cast<String>();
    if (participants.isEmpty ||
        !participants.contains(input.myName) ||
        participants.toSet().length != participants.length ||
        input.items.isEmpty ||
        input.items.map((item) => item.id).toSet().length !=
            input.items.length) {
      throw const FormatException('Invalid draft participants or items');
    }
    final pending = json['pending_input'] as Map<String, dynamic>?;
    final key = json['idempotency_key'] as String?;
    final spentAt = json['spent_at'] as String?;
    final hasPending = pending != null || key != null || spentAt != null;
    if (hasPending &&
        (key == null ||
            !RegExp(r'^[A-Za-z0-9._:-]{1,128}$').hasMatch(key) ||
            pending == null ||
            spentAt == null)) {
      throw const FormatException('Incomplete pending submission');
    }
    return SplitBillDraft(
      input: input,
      participants: List.unmodifiable(participants),
      pendingInput: pending == null ? null : _readInput(pending),
      idempotencyKey: key,
      spentAt: spentAt == null ? null : DateTime.parse(spentAt),
    );
  }

  SaveSplitBillInput get submissionInput => SaveSplitBillInput(
    title: input.title,
    taxPercent: input.taxPercent,
    deliveryFee: input.deliveryFee,
    myName: input.myName,
    saveMyShare: input.saveMyShare,
    category: input.category,
    items: input.items.where((item) => item.price > 0).toList(),
  );

  static SaveSplitBillInput _readInput(Map<String, dynamic> json) {
    final tax = (json['tax_percent'] as num).toDouble();
    final delivery = json['delivery_fee'] as int;
    if (!tax.isFinite || tax < 0 || tax > 100 || delivery < 0) {
      throw const FormatException('Invalid draft charges');
    }
    return SaveSplitBillInput(
      title: json['title'] as String,
      taxPercent: tax,
      deliveryFee: delivery,
      myName: json['my_name'] as String,
      saveMyShare: json['save_my_share'] as bool,
      category: json['category'] == null
          ? ExpenseCategory.makan
          : ExpenseCategory.fromApiValue(json['category'] as String),
      items: List.unmodifiable(
        (json['items'] as List<dynamic>).map((entry) {
          final item = entry as Map<String, dynamic>;
          final price = item['price'] as int;
          if (price < 0) throw const FormatException('Invalid draft price');
          return SplitBillItemInput(
            id: item['id'] as String,
            name: item['name'] as String,
            price: price,
            participants: List.unmodifiable(
              (item['participants'] as List<dynamic>).cast<String>(),
            ),
          );
        }),
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'input': input.toApiJson(),
    'participants': participants,
    'pending_input': pendingInput?.toApiJson(),
    'idempotency_key': idempotencyKey,
    'spent_at': spentAt?.toIso8601String(),
  };
}
