import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_split_bill_repository.dart';
import 'package:bonkuin/features/split_bill/split_bill_screen.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('calculates split bill, stays with confirmation, and returns true to home', (
    WidgetTester tester,
  ) async {
    final expenseRepo = FakeExpenseRepository(
      delay: Duration.zero,
      clock: () => DateTime(2026, 12, 13),
      initialExpenses: const [],
    );
    final splitRepo = FakeSplitBillRepository(
      expenseRepository: expenseRepo,
      delay: Duration.zero,
      clock: () => DateTime(2026, 12, 13),
    );
    bool? popResult;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  popResult = await SplitBillScreen.push(
                    context,
                    repository: splitRepo,
                  );
                },
                child: const Text('Buka Split'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Split'));
    await tester.pumpAndSettle();

    expect(find.text('Total pas'), findsNothing);

    await tester.ensureVisible(find.byKey(const ValueKey('item-name-0')));
    await tester.enterText(
      find.byKey(const ValueKey('item-name-0')),
      'Ayam bakar',
    );
    await tester.enterText(
      find.byKey(const ValueKey('item-price-0')),
      '30000',
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('tax-percent-field')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.byKey(const ValueKey('tax-percent-field')),
      '10',
    );
    await tester.enterText(
      find.byKey(const ValueKey('delivery-fee-field')),
      '12000',
    );
    await tester.pump();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('save-my-share-switch')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Total pas'), findsOneWidget);
    expect(find.text('Rp 22.500'), findsWidgets);

    // Toggle saveMyShare off changes CTA label to Simpan Split Bill.
    await tester.tap(find.byKey(const ValueKey('save-my-share-switch')));
    await tester.pump();
    expect(find.text('Simpan Split Bill'), findsOneWidget);

    // Toggle back on and save.
    await tester.tap(find.byKey(const ValueKey('save-my-share-switch')));
    await tester.pump();
    expect(find.text('Simpan Porsiku'), findsOneWidget);

    await tester.tap(find.text('Simpan Porsiku'));
    await tester.pumpAndSettle();

    // Remains on SplitBillScreen with confirmation banner and back button.
    expect(find.text('Kembali ke Beranda'), findsOneWidget);
    expect(find.textContaining('Rp 22.500'), findsWidgets);

    await tester.tap(find.text('Kembali ke Beranda'));
    await tester.pumpAndSettle();

    expect(popResult, isTrue);
    final saved = await expenseRepo.fetchByMonth('2026-12');
    expect(saved.length, 1);
    expect(saved.first.amount, 22500);
  });

  testWidgets('wraps participant toggles horizontally, meets 48dp targets, and clamps invalid numeric inputs', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final expenseRepo = FakeExpenseRepository(
      delay: Duration.zero,
      initialExpenses: const [],
    );
    final splitRepo = FakeSplitBillRepository(
      expenseRepository: expenseRepo,
      delay: Duration.zero,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => SplitBillScreen.push(context, repository: splitRepo),
              child: const Text('Buka Split'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Split'));
    await tester.pumpAndSettle();

    // Item participant toggle pills wrap side-by-side instead of full-width stacked, and >= 48dp tall.
    final akuToggle = find.byKey(const ValueKey('item-toggle-1-Aku'));
    final budiToggle = find.byKey(const ValueKey('item-toggle-1-Budi'));
    final akuRect = tester.getRect(akuToggle);
    final budiRect = tester.getRect(budiToggle);
    expect(akuRect.top, budiRect.top);
    expect(akuRect.height, greaterThanOrEqualTo(48));

    // Participant remove control meets >= 44x48 tap target and removes Budi without selecting Budi.
    final removeBudi = find.byKey(const ValueKey('remove-participant-Budi'));
    final removeSize = tester.getSize(removeBudi);
    expect(removeSize.width, greaterThanOrEqualTo(44));
    expect(removeSize.height, greaterThanOrEqualTo(48));

    await tester.tap(removeBudi);
    await tester.pump();
    expect(find.text('Budi'), findsNothing);
    expect(find.text('Aku (Porsiku)'), findsOneWidget);

    // Numeric tax field refuses 'NaN' and caps > 100 synchronously in UI controller.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('tax-percent-field')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.byKey(const ValueKey('tax-percent-field')),
      '150',
    );
    await tester.pump();
    final taxField = tester.widget<TextField>(
      find.byKey(const ValueKey('tax-percent-field')),
    );
    expect(taxField.controller!.text, '100');
  });

  testWidgets('shows disabled reason when saveMyShare is active with Rp 0 share and shows unassigned warning', (
    WidgetTester tester,
  ) async {
    final expenseRepo = FakeExpenseRepository(
      delay: Duration.zero,
      initialExpenses: const [],
    );
    final splitRepo = FakeSplitBillRepository(
      expenseRepository: expenseRepo,
      delay: Duration.zero,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => SplitBillScreen.push(context, repository: splitRepo),
              child: const Text('Buka Split'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Split'));
    await tester.pumpAndSettle();

    // Unassign both Aku & Budi on priced item 1 -> unassigned warning shows.
    await tester.ensureVisible(find.byKey(const ValueKey('item-price-0')));
    await tester.enterText(find.byKey(const ValueKey('item-price-0')), '20000');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('item-toggle-1-Aku')));
    await tester.tap(find.byKey(const ValueKey('item-toggle-1-Aku')));
    await tester.ensureVisible(find.byKey(const ValueKey('item-toggle-1-Budi')));
    await tester.tap(find.byKey(const ValueKey('item-toggle-1-Budi')));
    await tester.pumpAndSettle();

    expect(
      find.text('Pilih minimal 1 peserta untuk item ini.'),
      findsOneWidget,
    );

    // Assign only Budi so bill is complete, saveMyShare is true, but Aku's share is Rp 0.
    await tester.ensureVisible(find.byKey(const ValueKey('item-toggle-1-Budi')));
    await tester.tap(find.byKey(const ValueKey('item-toggle-1-Budi')));
    await tester.pumpAndSettle();

    expect(
      find.text('Pilih minimal 1 peserta untuk item ini.'),
      findsNothing,
    );
    expect(
      find.text(
        'Porsi Aku masih Rp 0. Libatkan Aku atau matikan catat otomatis.',
      ),
      findsOneWidget,
    );

    // Turning off saveMyShare clears the disabled hint and enables saving.
    await tester.ensureVisible(find.byKey(const ValueKey('save-my-share-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save-my-share-switch')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Porsi Aku masih Rp 0. Libatkan Aku atau matikan catat otomatis.',
      ),
      findsNothing,
    );
  });
}
