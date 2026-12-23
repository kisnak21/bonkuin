import 'dart:async';

import 'package:bonkuin/data/models/expense_draft.dart';
import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/network/idempotency_key.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/data/storage/user_data_storage.dart';
import 'package:bonkuin/features/expense/cubit/add_expense_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AddExpenseCubit extends Cubit<AddExpenseState> {
  AddExpenseCubit({
    required this.expenseRepository,
    this.initialExpense,
    this.userDataStorage,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(
         AddExpenseState(
           amount: initialExpense?.amount ?? 0,
           category: initialExpense?.category ?? ExpenseCategory.makan,
           note: initialExpense?.note ?? '',
           spentAt: initialExpense?.spentAt,
           isRestoring: initialExpense == null && userDataStorage != null,
         ),
       ) {
    if (state.isRestoring) unawaited(_restoreDraft());
  }

  static const int maxAmount = 999999999;

  final ExpenseRepository expenseRepository;
  final ExpenseModel? initialExpense;
  final UserDataStorage? userDataStorage;
  final DateTime Function() _clock;
  ExpenseDraftInput? _pendingInput;
  String? _pendingKey;
  bool _closing = false;

  ExpenseDraftInput _input() => ExpenseDraftInput(
    amount: state.amount,
    category: state.category,
    note: state.note.trim(),
    spentAt: state.spentAt,
  );

  bool _matchesPending(ExpenseDraftInput input) =>
      _pendingInput != null &&
      input.amount == _pendingInput!.amount &&
      input.category == _pendingInput!.category &&
      input.note == _pendingInput!.note &&
      (input.spentAt == null || input.spentAt == _pendingInput!.spentAt);

  Future<void> _restoreDraft() async {
    try {
      final json = await userDataStorage!.read('expense_draft');
      if (isClosed || _closing) return;
      if (json == null) {
        emit(state.copyWith(isRestoring: false));
        return;
      }
      final draft = ExpenseDraft.fromJson(json);
      _pendingInput = draft.pendingInput;
      _pendingKey = draft.idempotencyKey;
      emit(
        state.copyWith(
          amount: draft.input.amount,
          category: draft.input.category,
          note: draft.input.note,
          spentAt: draft.input.spentAt ?? draft.pendingInput?.spentAt,
          isRestoring: false,
          hasPendingSubmission: _pendingInput != null,
        ),
      );
    } catch (_) {
      if (!isClosed && !_closing) {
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

  Future<bool> _persistDraft() async {
    if (userDataStorage == null || initialExpense != null) return true;
    final snapshot = ExpenseDraft(
      input: _input(),
      pendingInput: _pendingInput,
      idempotencyKey: _pendingKey,
    ).toJson();
    try {
      await userDataStorage!.write('expense_draft', snapshot);
      if (!isClosed && !_closing) {
        emit(state.copyWith(clearDraftErrorMessage: true));
      }
      return true;
    } catch (_) {
      if (!isClosed && !_closing) {
        emit(
          state.copyWith(
            draftErrorMessage:
                'Draft belum tersimpan di perangkat. Coba simpan kembali.',
          ),
        );
      }
      return false;
    }
  }

  void _change(AddExpenseState next) {
    if (state.isRestoring || state.isSubmitting || isClosed || _closing) return;
    emit(next);
    unawaited(_persistDraft());
  }

  Future<void> _finishDraft(ExpenseDraftInput submitted, String key) async {
    if (userDataStorage == null) return;
    try {
      await userDataStorage!.update('expense_draft', (json) {
        if (json == null) return null;
        final draft = ExpenseDraft.fromJson(json);
        if (draft.idempotencyKey != key) return json;
        final input = draft.input;
        if (input.amount == submitted.amount &&
            input.category == submitted.category &&
            input.note == submitted.note &&
            (input.spentAt == null || input.spentAt == submitted.spentAt)) {
          return null;
        }
        return ExpenseDraft(input: input).toJson();
      });
    } catch (_) {
      // Keeping the confirmed key lets the next form safely replay the response.
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    await userDataStorage?.flush();
    await super.close();
  }

  void appendDigit(int digit) {
    if (digit < 0 || digit > 9) return;
    if (state.amount == 0 && digit == 0) return;
    final next = state.amount * 10 + digit;
    if (next > maxAmount) return;
    _change(state.copyWith(amount: next, clearErrorMessage: true));
  }

  void appendTripleZero() {
    if (state.amount == 0) return;
    final next = state.amount * 1000;
    if (next > maxAmount) return;
    _change(state.copyWith(amount: next, clearErrorMessage: true));
  }

  void backspace() {
    if (state.amount == 0) return;
    _change(
      state.copyWith(amount: state.amount ~/ 10, clearErrorMessage: true),
    );
  }

  void clearAmount() {
    _change(state.copyWith(amount: 0, clearErrorMessage: true));
  }

  void selectCategory(ExpenseCategory category) {
    _change(state.copyWith(category: category, clearErrorMessage: true));
  }

  void updateNote(String note) {
    _change(state.copyWith(note: note, clearErrorMessage: true));
  }

  void selectDate(DateTime date) {
    _change(
      state.copyWith(
        spentAt: DateTime(date.year, date.month, date.day),
        clearErrorMessage: true,
      ),
    );
  }

  Future<ExpenseModel?> submit() async {
    if (state.amount <= 0 ||
        state.isSubmitting ||
        state.isRestoring ||
        _closing) {
      return null;
    }
    final input = _input();
    if (!_matchesPending(input)) {
      final now = input.spentAt ?? _clock();
      _pendingInput = ExpenseDraftInput(
        amount: input.amount,
        category: input.category,
        note: input.note,
        spentAt: DateTime(now.year, now.month, now.day),
      );
      _pendingKey = createIdempotencyKey();
    }
    final submitted = _pendingInput!;
    final key = _pendingKey!;
    emit(state.copyWith(isSubmitting: true, clearErrorMessage: true));
    try {
      // Persist the request identity before sending money-related data.
      if (!await _persistDraft()) {
        if (!isClosed && !_closing) emit(state.copyWith(isSubmitting: false));
        return null;
      }
      if (_closing || isClosed) return null;
      final expense = initialExpense;
      final ExpenseModel saved;
      if (expense == null) {
        saved = await expenseRepository.createExpense(
          amount: submitted.amount,
          category: submitted.category,
          note: submitted.note,
          spentAt: submitted.spentAt!,
          idempotencyKey: key,
        );
      } else {
        saved = await expenseRepository.updateExpense(
          id: expense.id,
          amount: submitted.amount,
          category: submitted.category,
          note: submitted.note,
          spentAt: submitted.spentAt!,
        );
      }
      if (expense == null && !isClosed && !_closing) {
        await _finishDraft(submitted, key);
      }
      _pendingInput = null;
      _pendingKey = null;
      if (!isClosed && !_closing) {
        emit(state.copyWith(isSubmitting: false, hasPendingSubmission: false));
      }
      return saved;
    } catch (error) {
      if (!isClosed && !_closing) {
        emit(
          state.copyWith(
            isSubmitting: false,
            errorMessage: error.toString(),
            hasPendingSubmission: initialExpense == null,
          ),
        );
      }
      return null;
    }
  }
}
