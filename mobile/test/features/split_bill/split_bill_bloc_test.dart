import 'package:bloc_test/bloc_test.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_split_bill_repository.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_bloc.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_event.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  SplitBillBloc makeBloc({
    FakeExpenseRepository? expenseRepo,
    FakeSplitBillRepository? splitRepo,
  }) {
    final exp =
        expenseRepo ??
        FakeExpenseRepository(delay: Duration.zero, initialExpenses: const []);
    final split =
        splitRepo ??
        FakeSplitBillRepository(expenseRepository: exp, delay: Duration.zero);
    return SplitBillBloc(splitBillRepository: split);
  }

  group('SplitBillBloc', () {
    test(
      'saving an older draft leaves edits made during the request unsaved',
      () async {
        final expenseRepo = FakeExpenseRepository(
          delay: Duration.zero,
          initialExpenses: const [],
        );
        final bloc = makeBloc(
          splitRepo: FakeSplitBillRepository(
            expenseRepository: expenseRepo,
            delay: const Duration(milliseconds: 100),
          ),
        );
        addTearDown(bloc.close);
        bloc.add(
          SplitBillItemUpdated(id: bloc.state.items.first.id, price: 30000),
        );
        await bloc.stream.firstWhere(
          (state) => state.result.itemsSubtotal == 30000,
        );
        bloc.add(const SplitBillSubmitted());
        await bloc.stream.firstWhere((state) => state.isSubmitting);
        bloc.add(const SplitBillTitleChanged('Draft berikutnya'));
        await bloc.stream.firstWhere(
          (state) => state.title == 'Draft berikutnya',
        );
        await bloc.stream.firstWhere((state) => !state.isSubmitting);
        expect(bloc.state.didSaveAnyExpense, isTrue);
        expect(bloc.state.hasSavedCurrentDraft, isFalse);
        expect(bloc.state.canSubmit, isTrue);
      },
    );

    test('calculates reactive totals and flags unassigned item when all participants toggled off', () {
      final bloc = makeBloc();
      addTearDown(bloc.close);

      final firstItemId = bloc.state.items.first.id;
      bloc
        ..add(SplitBillItemUpdated(id: firstItemId, name: 'Ayam', price: 30000))
        ..add(const SplitBillTaxChanged(10))
        ..add(const SplitBillDeliveryChanged(12000));

      return expectLater(
        bloc.stream,
        emitsThrough(
          predicate<SplitBillState>(
            (s) =>
                s.result.isComplete &&
                s.result.grandTotal == 45000 &&
                s.myShareTotal == 22500,
          ),
        ),
      ).then((_) async {
        bloc
          ..add(
            SplitBillItemParticipantToggled(
              itemId: firstItemId,
              participantName: 'Aku',
            ),
          )
          ..add(
            SplitBillItemParticipantToggled(
              itemId: firstItemId,
              participantName: 'Budi',
            ),
          );
        await expectLater(
          bloc.stream,
          emitsThrough(
            predicate<SplitBillState>(
              (s) =>
                  !s.result.isComplete &&
                  s.result.unassignedItemIds.contains(firstItemId),
            ),
          ),
        );
      });
    });

    blocTest<SplitBillBloc, SplitBillState>(
      'saves split bill, records expense, blocks duplicate save until edited',
      build: () => makeBloc(),
      act: (bloc) async {
        final itemId = bloc.state.items.first.id;
        bloc
          ..add(const SplitBillTitleChanged('Makan siang'))
          ..add(
            SplitBillItemUpdated(id: itemId, name: 'Ayam bakar', price: 30000),
          )
          ..add(const SplitBillTaxChanged(10))
          ..add(const SplitBillDeliveryChanged(12000));
        await Future<void>.delayed(Duration.zero);

        bloc.add(const SplitBillSubmitted());
        await Future<void>.delayed(Duration.zero);

        // Second immediate submit is ignored because draft is already saved.
        bloc.add(const SplitBillSubmitted());
        await Future<void>.delayed(Duration.zero);
      },
      verify: (bloc) {
        expect(bloc.state.hasSavedCurrentDraft, isTrue);
        expect(bloc.state.didSaveAnyExpense, isTrue);
        expect(bloc.state.savedConfirmation, contains('Rp 22.500'));
      },
    );

    test('editing after save unlocks save button again', () async {
      final bloc = makeBloc();
      addTearDown(bloc.close);
      final itemId = bloc.state.items.first.id;

      bloc
        ..add(SplitBillItemUpdated(id: itemId, name: 'Kopi', price: 20000))
        ..add(const SplitBillSubmitted());
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.hasSavedCurrentDraft, isTrue);

      bloc.add(const SplitBillDeliveryChanged(4000));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.hasSavedCurrentDraft, isFalse);
      expect(bloc.state.savedConfirmation, isNull);
    });

    test('treats non-finite taxPercent safely as 0 without throwing', () async {
      final bloc = makeBloc();
      addTearDown(bloc.close);
      final itemId = bloc.state.items.first.id;

      bloc
        ..add(SplitBillItemUpdated(id: itemId, name: 'Kopi', price: 20000))
        ..add(const SplitBillTaxChanged(double.nan));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.taxPercent, 0);
      expect(bloc.state.result.totalTax, 0);
      expect(bloc.state.result.grandTotal, 20000);
    });
  });
}
