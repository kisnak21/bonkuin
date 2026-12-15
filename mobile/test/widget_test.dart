import 'package:bonkuin/app/app.dart';
import 'package:bonkuin/data/repositories/fake/fake_auth_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_split_bill_repository.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  testWidgets('BonkuinApp builds with Material 3 disabled and PRD tokens', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      BonkuinApp(
        authRepository: FakeAuthRepository(delay: Duration.zero),
        expenseRepository: FakeExpenseRepository(delay: Duration.zero),
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(Scaffold));
    final theme = Theme.of(context);

    expect(theme.useMaterial3, isFalse);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(AppColors.background, const Color(0xFFF7FAFC));
    expect(AppColors.surface, const Color(0xFFFFFFFF));
    expect(AppColors.borderSubtle, const Color(0xFFE2E8F0));
    expect(AppColors.accent, const Color(0xFF38BDF8));
    expect(AppColors.accentPressed, const Color(0xFF0284C7));
    expect(AppColors.ink, const Color(0xFF0F172A));
    expect(AppColors.inkMuted, const Color(0xFF64748B));
    expect(AppColors.expenseLarge, const Color(0xFFEF4444));
    expect(AppColors.positiveFill, const Color(0xFF10B981));

    final amountStyle = AppTypography.amountStyle(size: 32);
    expect(
      amountStyle.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
  });

  testWidgets('SketchPressable fires onTap under reduced motion', (
    WidgetTester tester,
  ) async {
    var tapped = 0;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SketchPressable(
              onTap: () => tapped++,
              semanticLabel: 'Tombol uji',
              child: const SizedBox(
                width: 120,
                height: 48,
                child: Center(child: Text('Catat')),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Catat'));
    await tester.pumpAndSettle();

    expect(tapped, 1);
  });

  testWidgets(
    'End-to-end flow holds at 360x640 with 1.3x text scaling and reduced motion',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();
      final authRepo = FakeAuthRepository(delay: Duration.zero);
      final expenseRepo = FakeExpenseRepository(
        delay: Duration.zero,
        clock: () => now,
        initialExpenses: const [],
      );
      final splitRepo = FakeSplitBillRepository(
        expenseRepository: expenseRepo,
        delay: Duration.zero,
        clock: () => now,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            textScaler: TextScaler.linear(1.3),
            disableAnimations: true,
          ),
          child: BonkuinApp(
            authRepository: authRepo,
            expenseRepository: expenseRepo,
            splitBillRepository: splitRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. LoginScreen
      await tester.tap(find.text('Isi akun demo'));
      await tester.pump();
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      // 2. HomeScreen empty -> open AddExpenseSheet
      expect(find.text('Belum ada catatan di bulan ini'), findsOneWidget);
      await tester.tap(find.text('Catat'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('2'));
      await tester.tap(find.text('5'));
      await tester.tap(find.text('000'));
      await tester.pump();
      await tester.tap(find.text('Ngopi'));
      await tester.pump();
      await tester.tap(find.text('Simpan Pengeluaran'));
      await tester.pumpAndSettle();

      expect(find.text('Rp 25.000'), findsWidgets);

      // 3. Open SplitBillScreen -> compute & save share -> return to HomeScreen
      await tester.tap(find.text('Split Bill'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('item-name-0')),
        'Ayam bakar',
      );
      await tester.enterText(
        find.byKey(const ValueKey('item-price-0')),
        '30000',
      );
      await tester.pump();

      await tester.tap(find.text('Simpan Porsiku'));
      await tester.pumpAndSettle();
      expect(find.text('Kembali ke Beranda'), findsOneWidget);

      await tester.tap(find.text('Kembali ke Beranda'));
      await tester.pumpAndSettle();

      // HomeScreen monthly total = 25.000 + 15.000 = 40.000 (header + today's group)
      expect(find.text('Rp 40.000'), findsNWidgets(2));
      expect(find.text('report keluar'), findsOneWidget);
      expect(
        find.text('Paling banyak di Ngopi · Rp 25.000 (63%)'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
