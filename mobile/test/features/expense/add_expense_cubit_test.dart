import 'package:bloc_test/bloc_test.dart';
import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/features/expense/cubit/add_expense_cubit.dart';
import 'package:bonkuin/features/expense/cubit/add_expense_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AddExpenseCubit', () {
    test(
      'saves a selected date and moves an edited expense to another month',
      () async {
        final repository = FakeExpenseRepository(
          delay: Duration.zero,
          initialExpenses: const [],
        );
        final cubit = AddExpenseCubit(
          expenseRepository: repository,
          clock: () => DateTime(2026, 12, 15),
        );
        addTearDown(cubit.close);
        cubit.appendDigit(5);
        cubit.selectDate(DateTime(2026, 11, 30, 19));
        final created = await cubit.submit();
        expect(created?.spentAt, DateTime(2026, 11, 30));
        final editCubit = AddExpenseCubit(
          expenseRepository: repository,
          initialExpense: created,
        );
        addTearDown(editCubit.close);
        editCubit.selectDate(DateTime(2026, 12, 1));
        editCubit.clearAmount();
        editCubit.appendDigit(8);
        editCubit.updateNote('');
        final updated = await editCubit.submit();
        expect(updated?.id, created?.id);
        expect(updated?.amount, 8);
        expect(updated?.spentAt, DateTime(2026, 12, 1));
        expect(await repository.fetchByMonth('2026-11'), isEmpty);
        expect(await repository.fetchByMonth('2026-12'), hasLength(1));
      },
    );

    test(
      'handles keypad digit entry, triple-zero, backspace, and max clamp',
      () {
        final repo = FakeExpenseRepository(delay: Duration.zero);
        final cubit = AddExpenseCubit(expenseRepository: repo);
        addTearDown(cubit.close);

        expect(cubit.state.amount, 0);
        expect(cubit.state.category, ExpenseCategory.makan);

        cubit.appendDigit(0);
        cubit.appendTripleZero();
        expect(cubit.state.amount, 0);

        cubit.appendDigit(2);
        cubit.appendDigit(5);
        cubit.appendTripleZero();
        expect(cubit.state.amount, 25000);

        cubit.backspace();
        expect(cubit.state.amount, 2500);

        // Fill up to 9 digits (250_012_345) then ensure extra digits are safely ignored.
        cubit.appendDigit(1);
        cubit.appendDigit(2);
        cubit.appendDigit(3);
        cubit.appendDigit(4);
        cubit.appendDigit(5);
        expect(cubit.state.amount, 250012345);
        cubit.appendDigit(9);
        expect(cubit.state.amount, 250012345);
      },
    );

    blocTest<AddExpenseCubit, AddExpenseState>(
      'submits created expense and clears submitting flag',
      build: () => AddExpenseCubit(
        expenseRepository: FakeExpenseRepository(
          delay: Duration.zero,
          initialExpenses: const [],
        ),
        clock: () => DateTime(2026, 12, 13),
      ),
      act: (cubit) async {
        cubit.appendDigit(2);
        cubit.appendDigit(5);
        cubit.appendTripleZero();
        cubit.selectCategory(ExpenseCategory.ngopi);
        cubit.updateNote('Kopi susu');
        await cubit.submit();
      },
      expect: () => [
        const AddExpenseState(amount: 2),
        const AddExpenseState(amount: 25),
        const AddExpenseState(amount: 25000),
        const AddExpenseState(amount: 25000, category: ExpenseCategory.ngopi),
        const AddExpenseState(
          amount: 25000,
          category: ExpenseCategory.ngopi,
          note: 'Kopi susu',
        ),
        const AddExpenseState(
          amount: 25000,
          category: ExpenseCategory.ngopi,
          note: 'Kopi susu',
          isSubmitting: true,
        ),
        const AddExpenseState(
          amount: 25000,
          category: ExpenseCategory.ngopi,
          note: 'Kopi susu',
          isSubmitting: false,
        ),
      ],
    );
  });
}
