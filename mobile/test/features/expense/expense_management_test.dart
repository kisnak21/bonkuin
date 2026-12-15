import 'package:bonkuin/app/app.dart';
import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/models/user_model.dart';
import 'package:bonkuin/data/repositories/fake/fake_auth_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/features/expense/add_expense_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';

Future<FakeExpenseRepository> openHome(WidgetTester tester) async {
  final now = DateTime.now();
  final repository = FakeExpenseRepository(
    delay: Duration.zero,
    initialExpenses: [
      ExpenseModel(
        id: 7,
        amount: 25000,
        category: ExpenseCategory.ngopi,
        note: 'Kopi sore',
        spentAt: DateTime(now.year, now.month, now.day),
        source: ExpenseSource.splitBill,
      ),
    ],
  );
  await tester.pumpWidget(
    BonkuinApp(
      authRepository: FakeAuthRepository(
        delay: Duration.zero,
        initialUser: const UserModel(
          id: 1,
          name: 'Aku',
          email: 'aku@bonkuin.id',
        ),
      ),
      expenseRepository: repository,
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  testWidgets(
    'tapping a transaction edits the same record and preserves its source',
    (tester) async {
      final repository = await openHome(tester);
      await tester.tap(find.text('Kopi sore'));
      await tester.pumpAndSettle();
      expect(find.text('Simpan Perubahan'), findsOneWidget);
      final sheet = find.byType(AddExpenseSheet);
      expect(
        find.descendant(of: sheet, matching: find.text('Rp 25.000')),
        findsOneWidget,
      );
      await tester.enterText(
        find.descendant(of: sheet, matching: find.byType(TextField)),
        'Makan sore',
      );
      await tester.tap(
        find.descendant(of: sheet, matching: find.text('Makan')),
      );
      await tester.ensureVisible(find.text('Simpan Perubahan'));
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();
      final now = DateTime.now();
      final items = await repository.fetchByMonth(
        '${now.year}-${now.month.toString().padLeft(2, '0')}',
      );
      expect(items, hasLength(1));
      expect(items.single.id, 7);
      expect(items.single.category, ExpenseCategory.makan);
      expect(items.single.note, 'Makan sore');
      expect(items.single.source, ExpenseSource.splitBill);
      expect(find.text('Makan sore'), findsOneWidget);
    },
  );

  testWidgets('swipe offers undo before deleting from the repository', (
    tester,
  ) async {
    final repository = await openHome(tester);
    await tester.drag(find.text('Kopi sore'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Kopi sore'), findsNothing);
    expect(find.text('Urungkan'), findsOneWidget);
    final now = DateTime.now();
    final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    expect(await repository.fetchByMonth(month), hasLength(1));
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(find.text('Kopi sore'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    expect(await repository.fetchByMonth(month), hasLength(1));
  });

  testWidgets('date picker saves a transaction in the selected month', (
    tester,
  ) async {
    final repository = await openHome(tester);
    await tester.tap(find.text('Catat'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('expense-date-picker')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('expense-date-picker')));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.byTooltip('Bulan sebelumnya'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.text('1'),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.pump();
    await tester.ensureVisible(find.text('Simpan Pengeluaran'));
    await tester.tap(find.text('Simpan Pengeluaran'));
    await tester.pumpAndSettle();
    final now = DateTime.now();
    final expectedDate = DateTime(now.year, now.month - 1, 1);
    final month =
        '${expectedDate.year}-${expectedDate.month.toString().padLeft(2, '0')}';
    final items = await repository.fetchByMonth(month);
    expect(items, hasLength(1));
    expect(items.single.spentAt, expectedDate);
    expect(items.single.amount, 5);
  });
}
