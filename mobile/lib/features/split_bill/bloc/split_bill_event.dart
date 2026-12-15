import 'package:bonkuin/data/models/expense_model.dart';
import 'package:equatable/equatable.dart';

sealed class SplitBillEvent extends Equatable {
  const SplitBillEvent();

  @override
  List<Object?> get props => [];
}

final class SplitBillStarted extends SplitBillEvent {
  const SplitBillStarted();
}

final class SplitBillDraftPersistenceChanged extends SplitBillEvent {
  const SplitBillDraftPersistenceChanged(this.failed);
  final bool failed;
  @override
  List<Object?> get props => [failed];
}

final class SplitBillTitleChanged extends SplitBillEvent {
  const SplitBillTitleChanged(this.title);
  final String title;
  @override
  List<Object?> get props => [title];
}

final class SplitBillParticipantAdded extends SplitBillEvent {
  const SplitBillParticipantAdded(this.name);
  final String name;
  @override
  List<Object?> get props => [name];
}

final class SplitBillParticipantRemoved extends SplitBillEvent {
  const SplitBillParticipantRemoved(this.name);
  final String name;
  @override
  List<Object?> get props => [name];
}

final class SplitBillMyNameSelected extends SplitBillEvent {
  const SplitBillMyNameSelected(this.name);
  final String name;
  @override
  List<Object?> get props => [name];
}

final class SplitBillItemAdded extends SplitBillEvent {
  const SplitBillItemAdded();
}

final class SplitBillItemRemoved extends SplitBillEvent {
  const SplitBillItemRemoved(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

final class SplitBillItemUpdated extends SplitBillEvent {
  const SplitBillItemUpdated({required this.id, this.name, this.price});
  final String id;
  final String? name;
  final int? price;
  @override
  List<Object?> get props => [id, name, price];
}

final class SplitBillItemParticipantToggled extends SplitBillEvent {
  const SplitBillItemParticipantToggled({
    required this.itemId,
    required this.participantName,
  });
  final String itemId;
  final String participantName;
  @override
  List<Object?> get props => [itemId, participantName];
}

final class SplitBillTaxChanged extends SplitBillEvent {
  const SplitBillTaxChanged(this.taxPercent);
  final double taxPercent;
  @override
  List<Object?> get props => [taxPercent];
}

final class SplitBillDeliveryChanged extends SplitBillEvent {
  const SplitBillDeliveryChanged(this.deliveryFee);
  final int deliveryFee;
  @override
  List<Object?> get props => [deliveryFee];
}

final class SplitBillSaveMyShareToggled extends SplitBillEvent {
  const SplitBillSaveMyShareToggled(this.saveMyShare);
  final bool saveMyShare;
  @override
  List<Object?> get props => [saveMyShare];
}

final class SplitBillSubmitted extends SplitBillEvent {
  const SplitBillSubmitted();
}

final class SplitBillCategoryChanged extends SplitBillEvent {
  const SplitBillCategoryChanged(this.category);
  final ExpenseCategory category;
  @override
  List<Object?> get props => [category];
}
