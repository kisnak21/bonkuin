import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/repositories/fake/fake_auth_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_split_bill_repository.dart';
import 'package:bonkuin/data/repositories/split_bill_repository.dart';
import 'package:bonkuin/features/auth/bloc/auth_bloc.dart';
import 'package:bonkuin/features/home/bloc/home_bloc.dart';
import 'package:bonkuin/features/home/bloc/home_event.dart';
import 'package:bonkuin/features/home/home_screen.dart';
import 'package:bonkuin/features/home/widgets/monthly_report_card.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:bonkuin/utils/monthly_report.dart';
import 'package:bonkuin/widgets/sketch_pressable.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget buildHome({
    required FakeExpenseRepository expenseRepo,
    required HomeBloc homeBloc,
  }) {
    final authRepo = FakeAuthRepository(delay: Duration.zero);
    final splitRepo = FakeSplitBillRepository(
      expenseRepository: expenseRepo,
      delay: Duration.zero,
    );
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<SplitBillRepository>.value(value: splitRepo),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthBloc(authRepository: authRepo)),
          BlocProvider.value(value: homeBloc),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: HomeScreen(expenseRepository: expenseRepo),
        ),
      ),
    );
  }

  testWidgets('displays monthly total, quick actions, and grouped transactions', (
    WidgetTester tester,
  ) async {
    final now = DateTime.now();
    final repo = FakeExpenseRepository(
      delay: Duration.zero,
      clock: () => now,
      initialExpenses: [
        ExpenseModel(
          id: 1,
          amount: 25000,
          category: ExpenseCategory.ngopi,
          note: 'Kopi susu',
          spentAt: DateTime(now.year, now.month, now.day),
        ),
      ],
    );
    final bloc = HomeBloc(expenseRepository: repo)..add(const HomeStarted());
    addTearDown(bloc.close);

    await tester.pumpWidget(buildHome(expenseRepo: repo, homeBloc: bloc));
    await tester.pumpAndSettle();

    expect(find.text('Rp 25.000'), findsWidgets);
    expect(find.text('Catat'), findsOneWidget);
    expect(find.text('Split Bill'), findsOneWidget);
    expect(find.text('Kopi susu'), findsOneWidget);
    expect(find.text('Hari ini'), findsOneWidget);
  });

  testWidgets('renders empty state and error retry state cleanly', (
    WidgetTester tester,
  ) async {
    final repo = FakeExpenseRepository(
      delay: Duration.zero,
      initialExpenses: const [],
    )..simulateFetchFailureOnce = true;

    final bloc = HomeBloc(expenseRepository: repo)..add(const HomeStarted());
    addTearDown(bloc.close);

    await tester.pumpWidget(buildHome(expenseRepo: repo, homeBloc: bloc));
    await tester.pumpAndSettle();

    expect(find.text('Muat Ulang'), findsOneWidget);

    await tester.tap(find.text('Muat Ulang'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada catatan di bulan ini'), findsOneWidget);
    expect(find.text('Catat sekarang'), findsOneWidget);
  });

  testWidgets('swipe left removes transaction optimistically', (
    WidgetTester tester,
  ) async {
    final now = DateTime.now();
    final repo = FakeExpenseRepository(
      delay: Duration.zero,
      clock: () => now,
      initialExpenses: [
        ExpenseModel(
          id: 1,
          amount: 25000,
          category: ExpenseCategory.ngopi,
          note: 'Kopi susu',
          spentAt: DateTime(now.year, now.month, now.day),
        ),
      ],
    );
    final bloc = HomeBloc(expenseRepository: repo)..add(const HomeStarted());
    addTearDown(bloc.close);

    await tester.pumpWidget(buildHome(expenseRepo: repo, homeBloc: bloc));
    await tester.pumpAndSettle();

    await tester.drag(find.text('Kopi susu'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text('Kopi susu'), findsNothing);
    expect(find.text('Belum ada catatan di bulan ini'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });

  testWidgets('meets 48dp touch targets and WCAG AA colors on HomeScreen & LogoutDialog', (
    WidgetTester tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final repo = FakeExpenseRepository(
        delay: Duration.zero,
        initialExpenses: const [],
      );
      final bloc = HomeBloc(expenseRepository: repo)..add(const HomeStarted());
      addTearDown(bloc.close);

      await tester.pumpWidget(buildHome(expenseRepo: repo, homeBloc: bloc));
      await tester.pumpAndSettle();

      final prevFinder = find.bySemanticsLabel('Bulan sebelumnya');
      final prevSize = tester.getSize(prevFinder);
      expect(prevSize.width, greaterThanOrEqualTo(48));
      expect(prevSize.height, greaterThanOrEqualTo(48));

      final ctaFinder = find.ancestor(
        of: find.text('Catat sekarang'),
        matching: find.byType(SketchPressable),
      );
      final ctaSize = tester.getSize(ctaFinder);
      expect(ctaSize.height, greaterThanOrEqualTo(48));
      expect(tester.getSemantics(ctaFinder).label, 'Catat sekarang');

      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();

      final cancelText = tester.widget<Text>(find.text('Batal'));
      final cancelColor = DefaultTextStyle.of(
        tester.element(find.text('Batal')),
      ).style.color;
      expect(cancelText.style?.color ?? cancelColor, AppColors.ink);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('restores transaction on failed swipe delete and retries deletion', (
    WidgetTester tester,
  ) async {
    final now = DateTime.now();
    final repo = FakeExpenseRepository(
      delay: Duration.zero,
      clock: () => now,
      initialExpenses: [
        ExpenseModel(
          id: 1,
          amount: 25000,
          category: ExpenseCategory.ngopi,
          note: 'Kopi susu',
          spentAt: DateTime(now.year, now.month, now.day),
        ),
      ],
    )..simulateDeleteFailureOnce = true;

    final bloc = HomeBloc(expenseRepository: repo)..add(const HomeStarted());
    addTearDown(bloc.close);

    await tester.pumpWidget(buildHome(expenseRepo: repo, homeBloc: bloc));
    await tester.pumpAndSettle();

    await tester.drag(find.text('Kopi susu'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    expect(find.text('Kopi susu'), findsOneWidget);
    expect(
      find.text('Gagal menghapus transaksi. Data dikembalikan.'),
      findsOneWidget,
    );
    expect(find.text('Coba Lagi'), findsOneWidget);

    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Kopi susu'), findsNothing);
    expect(find.text('Belum ada catatan di bulan ini'), findsOneWidget);
  });

  testWidgets('renders MonthlyReportCard ordered by category spend and updates live on delete', (
    WidgetTester tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final repo = FakeExpenseRepository(
      delay: Duration.zero,
      clock: () => now,
      initialExpenses: [
        ExpenseModel(
          id: 1,
          amount: 30000,
          category: ExpenseCategory.ngopi,
          note: 'Kopi 1',
          spentAt: today,
        ),
        ExpenseModel(
          id: 2,
          amount: 20000,
          category: ExpenseCategory.ngopi,
          note: 'Kopi 2',
          spentAt: today,
        ),
        ExpenseModel(
          id: 3,
          amount: 30000,
          category: ExpenseCategory.makan,
          note: 'Makan siang',
          spentAt: today,
        ),
        ExpenseModel(
          id: 4,
          amount: 20000,
          category: ExpenseCategory.transport,
          note: 'Ojek',
          spentAt: today,
        ),
      ],
    );
    final bloc = HomeBloc(expenseRepository: repo)..add(const HomeStarted());
    addTearDown(bloc.close);

    await tester.pumpWidget(buildHome(expenseRepo: repo, homeBloc: bloc));
    await tester.pumpAndSettle();

    expect(find.text('report keluar'), findsOneWidget);
    expect(find.text('4 transaksi'), findsOneWidget);
    expect(find.text('Paling banyak di Ngopi · Rp 50.000 (50%)'), findsOneWidget);

    final ngopiY = tester.getTopLeft(find.text('Ngopi (2x)')).dy;
    final makanY = tester.getTopLeft(find.text('Makan (1x)')).dy;
    final transportY = tester.getTopLeft(find.text('Transport (1x)')).dy;
    final lainnyaY = tester.getTopLeft(find.text('Lainnya')).dy;
    expect(ngopiY, lessThan(makanY));
    expect(makanY, lessThan(transportY));
    expect(transportY, lessThan(lainnyaY));

    final makanRowBefore = tester.element(
      find.byKey(const ValueKey(ExpenseCategory.makan)),
    );
    final ngopiRowBefore = tester.element(
      find.byKey(const ValueKey(ExpenseCategory.ngopi)),
    );

    await tester.ensureVisible(find.text('Kopi 1'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Kopi 1'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('report keluar'));
    await tester.pumpAndSettle();
    expect(find.text('3 transaksi'), findsOneWidget);
    expect(find.text('Paling banyak di Makan · Rp 30.000 (43%)'), findsOneWidget);
    expect(
      identical(
        tester.element(find.byKey(const ValueKey(ExpenseCategory.makan))),
        makanRowBefore,
      ),
      isTrue,
    );
    expect(
      identical(
        tester.element(find.byKey(const ValueKey(ExpenseCategory.ngopi))),
        ngopiRowBefore,
      ),
      isTrue,
    );
  });

  testWidgets('renders tied highlight, hides empty reports and retains cached reports on refresh failure', (
    WidgetTester tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final repo = FakeExpenseRepository(
      delay: Duration.zero,
      clock: () => now,
      initialExpenses: [
        ExpenseModel(
          id: 1,
          amount: 25000,
          category: ExpenseCategory.ngopi,
          note: 'Kopi',
          spentAt: today,
        ),
        ExpenseModel(
          id: 2,
          amount: 25000,
          category: ExpenseCategory.makan,
          note: 'Ayam',
          spentAt: today,
        ),
      ],
    );
    final bloc = HomeBloc(expenseRepository: repo)..add(const HomeStarted());
    addTearDown(bloc.close);

    await tester.pumpWidget(buildHome(expenseRepo: repo, homeBloc: bloc));
    await tester.pumpAndSettle();

    expect(
      find.text('Paling banyak (seri): Makan, Ngopi · Rp 25.000'),
      findsOneWidget,
    );

    // Move to previous month with no expenses -> report card hidden on empty state.
    await tester.tap(find.bySemanticsLabel('Bulan sebelumnya'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada catatan di bulan ini'), findsOneWidget);
    expect(find.text('report keluar'), findsNothing);

    // Failed refresh keeps the cached report for this month visible.
    repo.simulateFetchFailureOnce = true;
    await tester.tap(find.bySemanticsLabel('Bulan berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(find.text('report keluar'), findsOneWidget);
    expect(find.text('Pembaruan gagal. Menampilkan data terakhir.'), findsOneWidget);
  });

  testWidgets('MonthlyReportCard holds at 360x640 with 1.3x text scale and large Rupiah figures', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final repo = FakeExpenseRepository(
      delay: Duration.zero,
      clock: () => now,
      initialExpenses: [
        ExpenseModel(
          id: 1,
          amount: 99999999,
          category: ExpenseCategory.makan,
          note: 'Catering',
          spentAt: today,
        ),
        ExpenseModel(
          id: 2,
          amount: 1250000,
          category: ExpenseCategory.ngopi,
          note: 'Beans',
          spentAt: today,
        ),
      ],
    );
    final bloc = HomeBloc(expenseRepository: repo)..add(const HomeStarted());
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          textScaler: TextScaler.linear(1.3),
          disableAnimations: true,
        ),
        child: buildHome(expenseRepo: repo, homeBloc: bloc),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('report keluar'), findsOneWidget);
    expect(find.textContaining('Rp 99.999.999'), findsWidgets);

    expect(
      tester.getSize(find.text('Rp 99.999.999 · 99%')).height,
      lessThan(28),
    );

    final labelParagraph = tester.renderObject<RenderParagraph>(
      find.text('Makan (1x)'),
    );
    expect(labelParagraph.didExceedMaxLines, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hides report card while loading and renders zero-value fallback without accent bar', (
    WidgetTester tester,
  ) async {
    final loadingRepo = FakeExpenseRepository(
      delay: const Duration(milliseconds: 500),
      initialExpenses: const [],
    );
    final loadingBloc = HomeBloc(expenseRepository: loadingRepo)
      ..add(const HomeStarted());
    addTearDown(loadingBloc.close);

    await tester.pumpWidget(
      buildHome(expenseRepo: loadingRepo, homeBloc: loadingBloc),
    );
    await tester.pump();
    expect(find.text('Memuat catatan bulan ini...'), findsOneWidget);
    expect(find.text('report keluar'), findsNothing);
    await tester.pump(const Duration(milliseconds: 600));

    final now = DateTime.now();
    final zeroRepo = FakeExpenseRepository(
      delay: Duration.zero,
      clock: () => now,
      initialExpenses: [
        ExpenseModel(
          id: 1,
          amount: 0,
          category: ExpenseCategory.ngopi,
          note: 'Kopi gratis',
          spentAt: DateTime(now.year, now.month, now.day),
        ),
      ],
    );
    final zeroBloc = HomeBloc(expenseRepository: zeroRepo)
      ..add(const HomeStarted());
    addTearDown(zeroBloc.close);

    await tester.pumpWidget(buildHome(expenseRepo: zeroRepo, homeBloc: zeroBloc));
    await tester.pumpAndSettle();

    expect(
      find.text('Belum ada pengeluaran bernilai di bulan ini.'),
      findsOneWidget,
    );
    final accentBars = tester.widgetList<AnimatedContainer>(
      find.descendant(
        of: find.byType(MonthlyReportCard),
        matching: find.byType(AnimatedContainer),
      ),
    ).where((c) => (c.decoration as BoxDecoration?)?.color == AppColors.accentPressed);
    expect(accentBars, isEmpty);
  });

  testWidgets('groups row semantics, colors top vs non-top bars, uses split RichText spans, and scales header at 2.2x', (
    WidgetTester tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final summary = calculateMonthlyReport([
        ExpenseModel(
          id: 1,
          amount: 50000,
          category: ExpenseCategory.ngopi,
          spentAt: DateTime(2026, 12, 13),
        ),
        ExpenseModel(
          id: 2,
          amount: 25000,
          category: ExpenseCategory.makan,
          spentAt: DateTime(2026, 12, 13),
        ),
      ]).letWithCount(10000);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            textScaler: TextScaler.linear(2.2),
            disableAnimations: true,
          ),
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: MonthlyReportCard(summary: summary),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('10000 transaksi'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Highlight banner splits UI prose span (default tracking) from tabular numeric spans.
      final richHighlight = tester.widget<Text>(
        find.text('Paling banyak di Ngopi · Rp 50.000 (67%)'),
      );
      expect(richHighlight.textSpan, isNotNull);
      final spans = (richHighlight.textSpan! as TextSpan).children ?? const [];
      expect(spans.isNotEmpty, isTrue);
      expect(spans.first.style?.letterSpacing, isNull);
      expect(
        spans.any(
          (s) =>
              (s.style?.fontFeatures ?? const []).contains(
                const FontFeature.tabularFigures(),
              ),
        ),
        isTrue,
      );

      // Grouped single accessibility label per category row.
      expect(
        find.bySemanticsLabel('Ngopi, 1 transaksi, Rp 50.000, 67 persen'),
        findsOneWidget,
      );

      // Bar #1 uses AppColors.accentPressed while #2 uses AppColors.inkMuted.
      final ngopiBar = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byKey(const ValueKey(ExpenseCategory.ngopi)),
          matching: find.byType(AnimatedContainer),
        ),
      );
      final makanBar = tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byKey(const ValueKey(ExpenseCategory.makan)),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(
        (ngopiBar.decoration as BoxDecoration).color,
        AppColors.accentPressed,
      );
      expect((makanBar.decoration as BoxDecoration).color, AppColors.inkMuted);
    } finally {
      semantics.dispose();
    }
  });
}

extension on MonthlyReportSummary {
  MonthlyReportSummary letWithCount(int count) => MonthlyReportSummary(
    totalAmount: totalAmount,
    transactionCount: count,
    categories: categories,
    topCategories: topCategories,
  );
}
