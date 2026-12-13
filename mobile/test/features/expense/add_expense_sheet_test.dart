import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/features/expense/add_expense_sheet.dart';
import 'package:bonkuin/features/expense/widgets/category_chips.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('enters amount with custom keypad, picks category, and saves expense', (
    WidgetTester tester,
  ) async {
    final repo = FakeExpenseRepository(
      delay: Duration.zero,
      clock: () => DateTime(2026, 12, 13),
      initialExpenses: const [],
    );
    ExpenseModel? result;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await AddExpenseSheet.show(
                    context,
                    repository: repo,
                  );
                },
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(find.text('Rp 0'), findsOneWidget);

    await tester.tap(find.text('2'));
    await tester.tap(find.text('5'));
    await tester.tap(find.text('000'));
    await tester.pump();

    expect(find.text('Rp 25.000'), findsOneWidget);

    await tester.tap(find.text('Ngopi'));
    await tester.enterText(find.byType(TextField), 'Kopi susu sore');
    await tester.pump();

    await tester.tap(find.text('Simpan Pengeluaran'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.amount, 25000);
    expect(result!.category, ExpenseCategory.ngopi);
    expect(result!.note, 'Kopi susu sore');
  });

  testWidgets('keeps SafeArea inside the white sheet surface when bottom inset > 0', (
    WidgetTester tester,
  ) async {
    final repo = FakeExpenseRepository(
      delay: Duration.zero,
      initialExpenses: const [],
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(padding: EdgeInsets.only(bottom: 34)),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => AddExpenseSheet.show(context, repository: repo),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('add-expense-surface')),
        matching: find.byType(SafeArea),
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows keypad long-press hint, clears on long press, and fits 360x640 with viewInsets', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeExpenseRepository(
      delay: Duration.zero,
      initialExpenses: const [],
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 640),
          viewInsets: EdgeInsets.only(bottom: 240),
        ),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => AddExpenseSheet.show(context, repository: repo),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(find.text('Tahan Hapus untuk bersihkan semua'), findsOneWidget);

    await tester.tap(find.text('2'));
    await tester.tap(find.text('5'));
    await tester.pump();
    expect(find.text('Rp 25'), findsOneWidget);

    await tester.ensureVisible(find.text('Hapus'));
    await tester.longPress(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Rp 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('allows CategoryChips to expand vertically beyond 48dp at >= 2.0x text scale', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.6)),
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Center(
              child: CategoryChips(
                selected: ExpenseCategory.makan,
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      ),
    );

    final firstChipFinder = find.ancestor(
      of: find.text('Makan'),
      matching: find.byType(SketchPressable),
    );
    final chipRect = tester.getRect(firstChipFinder);
    final textRect = tester.getRect(find.text('Makan'));

    expect(chipRect.height, greaterThan(48));
    expect(textRect.bottom, lessThanOrEqualTo(chipRect.bottom));
    expect(tester.takeException(), isNull);
  });
}
