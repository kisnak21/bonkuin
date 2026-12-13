import 'package:bonkuin/data/models/expense_model.dart';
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
  });

  final String title;
  final double taxPercent;
  final int deliveryFee;
  final String myName;
  final bool saveMyShare;
  final List<SplitBillItemInput> items;

  @override
  List<Object?> get props => [
    title,
    taxPercent,
    deliveryFee,
    myName,
    saveMyShare,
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

  @override
  List<Object?> get props => [
    title,
    taxPercent,
    deliveryFee,
    result,
    savedExpense,
  ];
}
