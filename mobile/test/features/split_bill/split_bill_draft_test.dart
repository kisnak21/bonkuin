import 'dart:async';

import 'package:bonkuin/data/models/split_bill_model.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_split_bill_repository.dart';
import 'package:bonkuin/data/storage/user_data_storage.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_bloc.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_event.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _LostResponseRepository extends FakeSplitBillRepository {
  _LostResponseRepository(FakeExpenseRepository expenses)
    : super(expenseRepository: expenses, delay: Duration.zero);
  final Map<String, SplitBillSaveResponse> recorded = {};
  final List<({String? key, DateTime? date})> requests = [];
  bool loseNextResponse = true;

  @override
  Future<SplitBillSaveResponse> saveSplitBill(
    SaveSplitBillInput input, {
    String? idempotencyKey,
    DateTime? spentAt,
  }) async {
    requests.add((key: idempotencyKey, date: spentAt));
    final previous = recorded[idempotencyKey];
    if (previous != null) return previous;
    final saved = await super.saveSplitBill(input, spentAt: spentAt);
    if (idempotencyKey != null) recorded[idempotencyKey] = saved;
    if (loseNextResponse) {
      loseNextResponse = false;
      throw TimeoutException('Response lost after commit');
    }
    return saved;
  }
}

class _UnavailableStorage extends UserDataStorage {
  _UnavailableStorage()
    : super(userId: 1, apiBaseUrl: 'https://bonkuin.vercel.app');
  @override
  Future<void> write(String key, Map<String, dynamic> data) async =>
      throw StateError('Storage unavailable');
}

class _DelayedSaveRepository extends FakeSplitBillRepository {
  _DelayedSaveRepository(FakeExpenseRepository expenses)
    : super(expenseRepository: expenses, delay: Duration.zero);
  final started = Completer<void>();
  final release = Completer<void>();

  @override
  Future<SplitBillSaveResponse> saveSplitBill(
    SaveSplitBillInput input, {
    String? idempotencyKey,
    DateTime? spentAt,
  }) async {
    started.complete();
    await release.future;
    return super.saveSplitBill(input, spentAt: spentAt);
  }
}

Future<void> ready(SplitBillBloc bloc) async {
  if (bloc.state.isRestoring) {
    await bloc.stream.firstWhere((state) => !state.isRestoring);
  }
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test(
    'a late response from a closed form preserves edits in the reopened form',
    () async {
      final expenses = FakeExpenseRepository(
        delay: Duration.zero,
        initialExpenses: const [],
      );
      final repository = _DelayedSaveRepository(expenses);
      final storage = UserDataStorage(
        userId: 1,
        apiBaseUrl: 'https://bonkuin.vercel.app',
      );
      final first = SplitBillBloc(
        splitBillRepository: repository,
        userDataStorage: storage,
      );
      await ready(first);
      first.add(
        SplitBillItemUpdated(id: first.state.items.first.id, price: 30000),
      );
      await first.stream.firstWhere(
        (state) => state.result.itemsSubtotal == 30000,
      );
      first.add(const SplitBillSubmitted());
      await repository.started.future;
      await first.close();
      final reopened = SplitBillBloc(
        splitBillRepository: repository,
        userDataStorage: storage,
      );
      addTearDown(reopened.close);
      await ready(reopened);
      reopened.add(const SplitBillTitleChanged('Draft terbaru'));
      await reopened.stream.firstWhere(
        (state) => state.title == 'Draft terbaru',
      );
      await storage.flush();
      repository.release.complete();
      await Future<void>.delayed(Duration.zero);
      final savedDraft = await storage.read('split_bill_draft');
      expect(
        (savedDraft?['input'] as Map<String, dynamic>?)?['title'],
        'Draft terbaru',
      );
      expect(savedDraft?['idempotency_key'], isNull);
      expect(repository.savedBills, hasLength(1));
    },
  );

  test('reopened draft retries with the original key and date after a lost response', () async {
    final expenses = FakeExpenseRepository(
      delay: Duration.zero,
      initialExpenses: const [],
    );
    final server = _LostResponseRepository(expenses);
    final storage = UserDataStorage(
      userId: 1,
      apiBaseUrl: 'https://bonkuin.vercel.app',
    );
    final first = SplitBillBloc(
      splitBillRepository: server,
      userDataStorage: storage,
      clock: () => DateTime(2026, 12, 15, 23, 59),
    );
    await ready(first);
    first.add(
      SplitBillItemUpdated(
        id: first.state.items.first.id,
        name: 'Nasi',
        price: 30000,
      ),
    );
    await first.stream.firstWhere(
      (state) => state.result.itemsSubtotal == 30000,
    );
    first.add(const SplitBillSubmitted());
    await first.stream.firstWhere((state) => state.errorMessage != null);
    await first.close();
    final reopened = SplitBillBloc(
      splitBillRepository: server,
      userDataStorage: UserDataStorage(
        userId: 1,
        apiBaseUrl: 'https://bonkuin.vercel.app',
      ),
      clock: () => DateTime(2026, 12, 16, 0, 1),
    );
    addTearDown(reopened.close);
    await ready(reopened);
    reopened.add(const SplitBillSubmitted());
    await reopened.stream.firstWhere((state) => state.hasSavedCurrentDraft);
    await storage.flush();
    expect(server.savedBills, hasLength(1));
    expect(await expenses.fetchByMonth('2026-12'), hasLength(1));
    expect(server.requests[0].key, isNotNull);
    expect(server.requests[1], server.requests[0]);
    expect(server.requests[1].date, DateTime(2026, 12, 15, 23, 59));
    expect(await storage.read('split_bill_draft'), isNull);
  });

  test('restored draft preserves participants, charges and item IDs', () async {
    final expenses = FakeExpenseRepository(
      delay: Duration.zero,
      initialExpenses: const [],
    );
    final repository = FakeSplitBillRepository(
      expenseRepository: expenses,
      delay: Duration.zero,
    );
    final storage = UserDataStorage(
      userId: 1,
      apiBaseUrl: 'https://bonkuin.vercel.app',
    );
    final first = SplitBillBloc(
      splitBillRepository: repository,
      userDataStorage: storage,
    );
    await ready(first);
    first.add(const SplitBillParticipantAdded('Citra'));
    first.add(const SplitBillTaxChanged(11));
    first.add(const SplitBillDeliveryChanged(12000));
    first.add(const SplitBillSaveMyShareToggled(false));
    first.add(const SplitBillItemAdded());
    await first.stream.firstWhere((state) => state.items.length == 2);
    await first.close();
    final reopened = SplitBillBloc(
      splitBillRepository: repository,
      userDataStorage: storage,
    );
    addTearDown(reopened.close);
    await ready(reopened);
    expect(reopened.state.participants, ['Aku', 'Budi', 'Citra']);
    expect(reopened.state.taxPercent, 11);
    expect(reopened.state.deliveryFee, 12000);
    expect(reopened.state.saveMyShare, isFalse);
    reopened.add(const SplitBillItemAdded());
    await reopened.stream.firstWhere((state) => state.items.length == 3);
    expect(reopened.state.items.map((item) => item.id).toSet(), hasLength(3));
  });

  test('failed local storage warns without blocking a server save', () async {
    final expenses = FakeExpenseRepository(
      delay: Duration.zero,
      initialExpenses: const [],
    );
    final repository = FakeSplitBillRepository(
      expenseRepository: expenses,
      delay: Duration.zero,
    );
    final bloc = SplitBillBloc(
      splitBillRepository: repository,
      userDataStorage: _UnavailableStorage(),
    );
    addTearDown(bloc.close);
    await ready(bloc);
    bloc.add(SplitBillItemUpdated(id: bloc.state.items.first.id, price: 30000));
    await bloc.stream.firstWhere((state) => state.draftErrorMessage != null);
    bloc.add(const SplitBillSubmitted());
    await bloc.stream.firstWhere((state) => state.hasSavedCurrentDraft);
    expect(repository.savedBills, hasLength(1));
  });
}
