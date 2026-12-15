import 'dart:async';

import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/models/split_bill_draft.dart';
import 'package:bonkuin/data/models/split_bill_model.dart';
import 'package:bonkuin/data/network/idempotency_key.dart';
import 'package:bonkuin/data/repositories/split_bill_repository.dart';
import 'package:bonkuin/data/storage/user_data_storage.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_event.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_state.dart';
import 'package:bonkuin/utils/rupiah_formatter.dart';
import 'package:bonkuin/utils/split_calculator.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SplitBillBloc extends Bloc<SplitBillEvent, SplitBillState> {
  SplitBillBloc({
    required this.splitBillRepository,
    this.userDataStorage,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(_initialState().copyWith(isRestoring: userDataStorage != null)) {
    on<SplitBillStarted>(_onStarted);
    on<SplitBillDraftPersistenceChanged>(_onPersistenceChanged);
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
    on<SplitBillCategoryChanged>(
      (event, emit) => _emitDraft(emit, category: event.category),
    );
    on<SplitBillSubmitted>(_onSubmitted);
    if (userDataStorage != null) add(const SplitBillStarted());
  }

  final SplitBillRepository splitBillRepository;
  final UserDataStorage? userDataStorage;
  final DateTime Function() _clock;
  SaveSplitBillInput? _pendingInput;
  String? _pendingKey;
  DateTime? _pendingSpentAt;
  int _nextItemCounter = 2;
  bool _closing = false;

  @override
  Future<void> close() async {
    _closing = true;
    await super.close();
    await userDataStorage?.flush();
  }

  Future<void> _onStarted(
    SplitBillStarted event,
    Emitter<SplitBillState> emit,
  ) async {
    try {
      final json = await userDataStorage?.read('split_bill_draft');
      if (emit.isDone) return;
      if (json == null) {
        emit(state.copyWith(isRestoring: false));
        return;
      }
      final draft = SplitBillDraft.fromJson(json);
      final input = draft.input;
      _pendingInput = draft.pendingInput;
      _pendingKey = draft.idempotencyKey;
      _pendingSpentAt = draft.spentAt;
      for (final item in input.items) {
        final id = int.tryParse(item.id) ?? 0;
        if (id >= _nextItemCounter) _nextItemCounter = id + 1;
      }
      emit(
        state.copyWith(
          isRestoring: false,
          title: input.title,
          items: input.items,
          participants: draft.participants,
          myName: input.myName,
          taxPercent: input.taxPercent,
          deliveryFee: input.deliveryFee,
          saveMyShare: input.saveMyShare,
          category: input.category,
          result: _recompute(
            items: input.items,
            participants: draft.participants,
            taxPercent: input.taxPercent,
            deliveryFee: input.deliveryFee,
          ),
        ),
      );
    } catch (_) {
      if (!emit.isDone) {
        emit(
          state.copyWith(
            isRestoring: false,
            draftErrorMessage:
                'Draft sebelumnya belum bisa dimuat dari perangkat.',
          ),
        );
      }
    }
  }

  SplitBillDraft _draft() => SplitBillDraft(
    input: SaveSplitBillInput(
      title: state.title,
      taxPercent: state.taxPercent,
      deliveryFee: state.deliveryFee,
      myName: state.myName,
      saveMyShare: state.saveMyShare,
      category: state.category,
      items: state.items,
    ),
    participants: state.participants,
    pendingInput: _pendingInput,
    idempotencyKey: _pendingKey,
    spentAt: _pendingSpentAt,
  );

  void _reportPersistence(bool failed) {
    if (!isClosed && !_closing) add(SplitBillDraftPersistenceChanged(failed));
  }

  void _onPersistenceChanged(
    SplitBillDraftPersistenceChanged event,
    Emitter<SplitBillState> emit,
  ) {
    emit(
      state.copyWith(
        draftErrorMessage: event.failed
            ? 'Draft belum tersimpan di perangkat.'
            : null,
        clearDraftErrorMessage: !event.failed,
      ),
    );
  }

  Future<void> _persistDraft() async {
    if (userDataStorage == null) return;
    final snapshot = _draft().toJson();
    try {
      await userDataStorage!.write('split_bill_draft', snapshot);
      _reportPersistence(false);
    } catch (_) {
      _reportPersistence(true);
    }
  }

  Future<void> _finishSavedDraft(
    SaveSplitBillInput submitted,
    String? key,
  ) async {
    if (userDataStorage == null) return;
    try {
      await userDataStorage!.update('split_bill_draft', (json) {
        if (json == null) return null;
        final draft = SplitBillDraft.fromJson(json);
        if (draft.idempotencyKey != key) return json;
        if (draft.submissionInput == submitted) return null;
        return SplitBillDraft(
          input: draft.input,
          participants: draft.participants,
        ).toJson();
      });
      _reportPersistence(false);
    } catch (_) {
      _reportPersistence(true);
    }
  }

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
    ExpenseCategory? category,
  }) {
    if (state.isRestoring) return;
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
        category: category,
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
    unawaited(_persistDraft());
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
    category: state.category,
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
      final submittedKey = _pendingKey;
      await _persistDraft();
      final response = await splitBillRepository.saveSplitBill(
        input,
        idempotencyKey: submittedKey,
        spentAt: _pendingSpentAt,
      );
      _pendingInput = null;
      _pendingKey = null;
      _pendingSpentAt = null;
      final savedCurrentDraft = input == _submissionInput();
      final confirmation = response.savedExpense != null
          ? 'Porsi ${RupiahFormatter.format(response.savedExpense!.amount)} tercatat ke pengeluaran.'
          : 'Split bill tersimpan.';
      if (!emit.isDone) {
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
      }
      await _finishSavedDraft(input, submittedKey);
    } catch (error) {
      if (!emit.isDone) {
        emit(
          state.copyWith(isSubmitting: false, errorMessage: error.toString()),
        );
      }
    }
  }
}
