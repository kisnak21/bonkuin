import 'package:bonkuin/data/models/split_bill_model.dart';
import 'package:bonkuin/data/network/idempotency_key.dart';
import 'package:bonkuin/data/repositories/split_bill_repository.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_event.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_state.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/utils/split_calculator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SplitBillBloc extends Bloc<SplitBillEvent, SplitBillState> {
  SplitBillBloc({required this.splitBillRepository, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(_initialState()) {
    on<SplitBillTitleChanged>(_onTitleChanged);
    on<SplitBillParticipantAdded>(_onParticipantAdded);
    on<SplitBillParticipantRemoved>(_onParticipantRemoved);
    on<SplitBillMyNameSelected>(_onMyNameSelected);
    on<SplitBillItemAdded>(_onItemAdded);
    on<SplitBillItemRemoved>(_onItemRemoved);
    on<SplitBillItemUpdated>(_onItemUpdated);
    on<SplitBillItemParticipantToggled>(_onItemParticipantToggled);
    on<SplitBillTaxChanged>(_onTaxChanged);
    on<SplitBillDeliveryChanged>(_onDeliveryChanged);
    on<SplitBillSaveMyShareToggled>(_onSaveMyShareToggled);
    on<SplitBillSubmitted>(_onSubmitted);
  }

  final SplitBillRepository splitBillRepository;
  final DateTime Function() _clock;
  SaveSplitBillInput? _pendingInput;
  String? _pendingKey;
  DateTime? _pendingSpentAt;
  int _nextItemCounter = 2;

  static SplitBillState _initialState() {
    const participants = ['Aku', 'Budi'];
    const items = [
      SplitBillItemInput(
        id: '1',
        name: '',
        price: 0,
        participants: participants,
      ),
    ];
    return SplitBillState(
      result: _recompute(
        items: items,
        participants: participants,
        taxPercent: 0,
        deliveryFee: 0,
      ),
    );
  }

  static SplitCalcResult _recompute({
    required List<SplitBillItemInput> items,
    required List<String> participants,
    required double taxPercent,
    required int deliveryFee,
  }) {
    return calculateSplitBill(
      items: items.map((e) => e.toCalcItem()).toList(),
      taxPercent: taxPercent,
      deliveryFee: deliveryFee,
      knownParticipants: participants,
    );
  }

  void _emitDraft(
    Emitter<SplitBillState> emit, {
    String? title,
    List<String>? participants,
    String? myName,
    List<SplitBillItemInput>? items,
    double? taxPercent,
    int? deliveryFee,
    bool? saveMyShare,
  }) {
    final nextParticipants = participants ?? state.participants;
    final nextItems = items ?? state.items;
    final nextTax = taxPercent ?? state.taxPercent;
    final nextDelivery = deliveryFee ?? state.deliveryFee;

    emit(
      state.copyWith(
        title: title,
        participants: nextParticipants,
        myName: myName,
        items: nextItems,
        taxPercent: nextTax,
        deliveryFee: nextDelivery,
        saveMyShare: saveMyShare,
        result: _recompute(
          items: nextItems,
          participants: nextParticipants,
          taxPercent: nextTax,
          deliveryFee: nextDelivery,
        ),
        hasSavedCurrentDraft: false,
        clearSavedConfirmation: true,
        clearErrorMessage: true,
      ),
    );
  }

  void _onTitleChanged(
    SplitBillTitleChanged event,
    Emitter<SplitBillState> emit,
  ) {
    _emitDraft(emit, title: event.title);
  }

  void _onParticipantAdded(
    SplitBillParticipantAdded event,
    Emitter<SplitBillState> emit,
  ) {
    final clean = event.name.trim();
    if (clean.isEmpty) return;
    final exists = state.participants.any(
      (p) => p.toLowerCase() == clean.toLowerCase(),
    );
    if (exists) return;
    _emitDraft(emit, participants: [...state.participants, clean]);
  }

  void _onParticipantRemoved(
    SplitBillParticipantRemoved event,
    Emitter<SplitBillState> emit,
  ) {
    if (state.participants.length <= 1) return;
    final nextParticipants = state.participants
        .where((p) => p != event.name)
        .toList();
    final nextMyName = nextParticipants.contains(state.myName)
        ? state.myName
        : nextParticipants.first;
    final nextItems = state.items
        .map(
          (item) => item.copyWith(
            participants: item.participants
                .where((p) => p != event.name)
                .toList(),
          ),
        )
        .toList();
    _emitDraft(
      emit,
      participants: nextParticipants,
      myName: nextMyName,
      items: nextItems,
    );
  }

  void _onMyNameSelected(
    SplitBillMyNameSelected event,
    Emitter<SplitBillState> emit,
  ) {
    if (!state.participants.contains(event.name)) return;
    _emitDraft(emit, myName: event.name);
  }

  void _onItemAdded(SplitBillItemAdded event, Emitter<SplitBillState> emit) {
    final newItem = SplitBillItemInput(
      id: '${_nextItemCounter++}',
      name: '',
      price: 0,
      participants: List.unmodifiable(state.participants),
    );
    _emitDraft(emit, items: [...state.items, newItem]);
  }

  void _onItemRemoved(
    SplitBillItemRemoved event,
    Emitter<SplitBillState> emit,
  ) {
    if (state.items.length <= 1) return;
    _emitDraft(
      emit,
      items: state.items.where((i) => i.id != event.id).toList(),
    );
  }

  void _onItemUpdated(
    SplitBillItemUpdated event,
    Emitter<SplitBillState> emit,
  ) {
    final nextItems = state.items
        .map(
          (item) => item.id == event.id
              ? item.copyWith(name: event.name, price: event.price)
              : item,
        )
        .toList();
    _emitDraft(emit, items: nextItems);
  }

  void _onItemParticipantToggled(
    SplitBillItemParticipantToggled event,
    Emitter<SplitBillState> emit,
  ) {
    final nextItems = state.items.map((item) {
      if (item.id != event.itemId) return item;
      final list = [...item.participants];
      if (list.contains(event.participantName)) {
        list.remove(event.participantName);
      } else {
        list.add(event.participantName);
      }
      return item.copyWith(participants: list);
    }).toList();
    _emitDraft(emit, items: nextItems);
  }

  void _onTaxChanged(SplitBillTaxChanged event, Emitter<SplitBillState> emit) {
    final safeTax = (!event.taxPercent.isFinite || event.taxPercent < 0)
        ? 0.0
        : event.taxPercent.clamp(0.0, 100.0);
    _emitDraft(emit, taxPercent: safeTax);
  }

  void _onDeliveryChanged(
    SplitBillDeliveryChanged event,
    Emitter<SplitBillState> emit,
  ) {
    _emitDraft(
      emit,
      deliveryFee: event.deliveryFee < 0 ? 0 : event.deliveryFee,
    );
  }

  void _onSaveMyShareToggled(
    SplitBillSaveMyShareToggled event,
    Emitter<SplitBillState> emit,
  ) {
    _emitDraft(emit, saveMyShare: event.saveMyShare);
  }

  SaveSplitBillInput _submissionInput() => SaveSplitBillInput(
    title: state.title,
    taxPercent: state.taxPercent,
    deliveryFee: state.deliveryFee,
    myName: state.myName,
    saveMyShare: state.saveMyShare,
    items: state.items.where((item) => item.price > 0).toList(),
  );

  Future<void> _onSubmitted(
    SplitBillSubmitted event,
    Emitter<SplitBillState> emit,
  ) async {
    if (!state.canSubmit) return;
    final input = _submissionInput();
    if (_pendingInput != input) {
      _pendingInput = input;
      _pendingKey = createIdempotencyKey();
      _pendingSpentAt = _clock();
    }
    emit(state.copyWith(isSubmitting: true, clearErrorMessage: true));
    try {
      final response = await splitBillRepository.saveSplitBill(
        input,
        idempotencyKey: _pendingKey,
        spentAt: _pendingSpentAt,
      );
      _pendingInput = null;
      final savedCurrentDraft = input == _submissionInput();
      final confirmation = response.savedExpense != null
          ? 'Porsi ${RupiahFormatter.format(response.savedExpense!.amount)} tercatat ke pengeluaran.'
          : 'Split bill tersimpan.';
      emit(
        state.copyWith(
          isSubmitting: false,
          hasSavedCurrentDraft: savedCurrentDraft,
          didSaveAnyExpense:
              state.didSaveAnyExpense || response.savedExpense != null,
          savedConfirmation: savedCurrentDraft ? confirmation : null,
          clearSavedConfirmation: !savedCurrentDraft,
        ),
      );
    } catch (error) {
      emit(state.copyWith(isSubmitting: false, errorMessage: error.toString()));
    }
  }
}
