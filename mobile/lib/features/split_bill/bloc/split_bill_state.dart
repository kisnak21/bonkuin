import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/models/split_bill_model.dart';
import 'package:bonkuin/utils/split_calculator.dart';
import 'package:equatable/equatable.dart';

class SplitBillState extends Equatable {
  const SplitBillState({
    this.title = '',
    this.participants = const ['Aku', 'Budi'],
    this.myName = 'Aku',
    this.items = const [
      SplitBillItemInput(
        id: '1',
        name: '',
        price: 0,
        participants: ['Aku', 'Budi'],
      ),
    ],
    this.taxPercent = 0,
    this.deliveryFee = 0,
    this.saveMyShare = true,
    this.category = ExpenseCategory.makan,
    required this.result,
    this.isSubmitting = false,
    this.hasSavedCurrentDraft = false,
    this.didSaveAnyExpense = false,
    this.savedConfirmation,
    this.errorMessage,
    this.isRestoring = false,
    this.draftErrorMessage,
  });

  final String title;
  final List<String> participants;
  final String myName;
  final List<SplitBillItemInput> items;
  final double taxPercent;
  final int deliveryFee;
  final bool saveMyShare;
  final ExpenseCategory category;
  final SplitCalcResult result;
  final bool isSubmitting;
  final bool hasSavedCurrentDraft;
  final bool didSaveAnyExpense;
  final String? savedConfirmation;
  final String? errorMessage;
  final bool isRestoring;
  final String? draftErrorMessage;

  int get myShareTotal {
    final share = result.perPerson.cast<SplitPersonShare?>().firstWhere(
      (p) => p?.name == myName,
      orElse: () => null,
    );
    return share?.total ?? 0;
  }

  bool get canSubmit {
    if (isRestoring || isSubmitting || hasSavedCurrentDraft) return false;
    if (!result.isComplete || result.itemsSubtotal <= 0) return false;
    if (saveMyShare && myShareTotal <= 0) return false;
    return true;
  }

  String? get submitDisabledHint {
    if (isSubmitting || hasSavedCurrentDraft || canSubmit) return null;
    if (result.unassignedItemIds.isNotEmpty) {
      return 'Pilih minimal 1 peserta untuk semua item berharga.';
    }
    if (result.itemsSubtotal <= 0) return null;
    if (saveMyShare && myShareTotal <= 0) {
      return 'Porsi $myName masih Rp 0. Libatkan $myName atau matikan catat otomatis.';
    }
    return null;
  }

  SplitBillState copyWith({
    String? title,
    List<String>? participants,
    String? myName,
    List<SplitBillItemInput>? items,
    double? taxPercent,
    int? deliveryFee,
    bool? saveMyShare,
    ExpenseCategory? category,
    SplitCalcResult? result,
    bool? isSubmitting,
    bool? hasSavedCurrentDraft,
    bool? didSaveAnyExpense,
    String? savedConfirmation,
    bool clearSavedConfirmation = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    bool? isRestoring,
    String? draftErrorMessage,
    bool clearDraftErrorMessage = false,
  }) {
    return SplitBillState(
      title: title ?? this.title,
      participants: participants ?? this.participants,
      myName: myName ?? this.myName,
      items: items ?? this.items,
      taxPercent: taxPercent ?? this.taxPercent,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      saveMyShare: saveMyShare ?? this.saveMyShare,
      category: category ?? this.category,
      result: result ?? this.result,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      hasSavedCurrentDraft: hasSavedCurrentDraft ?? this.hasSavedCurrentDraft,
      didSaveAnyExpense: didSaveAnyExpense ?? this.didSaveAnyExpense,
      savedConfirmation: clearSavedConfirmation
          ? null
          : (savedConfirmation ?? this.savedConfirmation),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      isRestoring: isRestoring ?? this.isRestoring,
      draftErrorMessage: clearDraftErrorMessage
          ? null
          : draftErrorMessage ?? this.draftErrorMessage,
    );
  }

  @override
  List<Object?> get props => [
    title,
    participants,
    myName,
    items,
    taxPercent,
    deliveryFee,
    saveMyShare,
    category,
    result,
    isSubmitting,
    hasSavedCurrentDraft,
    didSaveAnyExpense,
    savedConfirmation,
    errorMessage,
    isRestoring,
    draftErrorMessage,
  ];
}
