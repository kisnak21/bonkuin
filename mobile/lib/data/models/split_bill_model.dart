import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/utils/split_calculator.dart';
import 'package:equatable/equatable.dart';

class SplitBillItemInput extends Equatable {
  const SplitBillItemInput({
    required this.id,
    required this.name,
    required this.price,
    required this.participants,
  });

  final String id;
  final String name;
  final int price;
  final List<String> participants;

  SplitBillItemInput copyWith({
    String? id,
    String? name,
    int? price,
    List<String>? participants,
  }) {
    return SplitBillItemInput(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      participants: participants ?? this.participants,
    );
  }

  SplitCalcItem toCalcItem() => SplitCalcItem(
    id: id,
    name: name,
    price: price,
    participants: participants,
  );

  Map<String, dynamic> toApiJson() => {
    'id': id,
    'name': name,
    'price': price,
    'participants': participants,
  };

  @override
  List<Object?> get props => [id, name, price, participants];
}

class SaveSplitBillInput extends Equatable {
  const SaveSplitBillInput({
    required this.title,
    required this.taxPercent,
    required this.deliveryFee,
    required this.myName,
    required this.saveMyShare,
    required this.items,
    this.category = ExpenseCategory.makan,
  });

  final String title;
  final double taxPercent;
  final int deliveryFee;
  final String myName;
  final bool saveMyShare;
  final ExpenseCategory category;
  final List<SplitBillItemInput> items;

  Map<String, dynamic> toApiJson({DateTime? spentAt}) => {
    'title': title,
    'tax_percent': taxPercent,
    'delivery_fee': deliveryFee,
    'my_name': myName,
    'save_my_share': saveMyShare,
    'category': category.label,
    if (spentAt != null) 'spent_at': RupiahFormatter.formatApiDate(spentAt),
    'items': [for (final item in items) item.toApiJson()],
  };

  @override
  List<Object?> get props => [
    title,
    taxPercent,
    deliveryFee,
    myName,
    saveMyShare,
    category,
    items,
  ];
}

class SplitBillSaveResponse extends Equatable {
  const SplitBillSaveResponse({
    required this.title,
    required this.taxPercent,
    required this.deliveryFee,
    required this.result,
    this.savedExpense,
  });

  final String title;
  final double taxPercent;
  final int deliveryFee;
  final SplitCalcResult result;
  final ExpenseModel? savedExpense;

  factory SplitBillSaveResponse.fromJson(Map<String, dynamic> json) {
    final bill = json['split_bill'] as Map<String, dynamic>;
    final rawPerPerson = (json['per_person'] as List<dynamic>? ?? const []);
    final shares = <SplitPersonShare>[
      for (final entry in rawPerPerson.cast<Map<String, dynamic>>())
        SplitPersonShare(
          name: entry['name'] as String,
          subtotal: (entry['subtotal'] as num).toInt(),
          taxShare: (entry['tax_share'] as num).toInt(),
          deliveryShare: (entry['delivery_share'] as num).toInt(),
          total: (entry['total'] as num).toInt(),
        ),
    ];

    final deliveryFee = (bill['delivery_fee'] as num).toInt();
    final savedExpenseJson = json['saved_expense'] as Map<String, dynamic>?;

    return SplitBillSaveResponse(
      title: bill['title'] as String,
      taxPercent: (bill['tax_percent'] as num).toDouble(),
      deliveryFee: deliveryFee,
      result: SplitCalcResult(
        itemsSubtotal: (bill['items_subtotal'] as num).toInt(),
        totalTax: (bill['total_tax'] as num).toInt(),
        deliveryFee: deliveryFee,
        grandTotal: (bill['total_amount'] as num).toInt(),
        perPerson: List.unmodifiable(shares),
        isComplete: true,
        unassignedItemIds: const {},
      ),
      savedExpense: savedExpenseJson == null
          ? null
          : ExpenseModel.fromJson(savedExpenseJson),
    );
  }

  @override
  List<Object?> get props => [
    title,
    taxPercent,
    deliveryFee,
    result,
    savedExpense,
  ];
}
