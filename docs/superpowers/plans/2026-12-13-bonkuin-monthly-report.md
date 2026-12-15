# Bonkuin Monthly Report Implementation Plan

> **Status per 2026-12-15:** Rencana laporan bulanan telah diselesaikan pada `38ac789`.
> **Cakupan checklist:** Catatan pengerjaan dan verifikasi laporan tahap awal. Perubahan cache dan refresh pada Beranda serta verifikasi yang tertunda mengikuti [STATUS.md](../../STATUS.md).

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add an inline Monthly Report Card (`MonthlyReportCard`) to `HomeScreen` backed by a deterministic Rupiah category aggregator (`calculateMonthlyReport`) so monthly spending totals and the highest-spend category (`Makan`, `Ngopi`, `Transport`, `Lainnya`) are immediately visible without extra taps.

**Architecture:** Compute `MonthlyReportSummary` purely from `HomeState.expenses` in `mobile/lib/utils/monthly_report.dart` using whole `int` Rupiah amounts and largest-remainder whole percentages summing to `100%`. Render `MonthlyReportCard` directly inside `HomeScreen` beneath `QuickActionRow` whenever `state.status == HomeStatus.loaded && state.expenses.isNotEmpty`, reusing Style 1B tokens and `SketchSurface`.

**Tech Stack:** Flutter 3.50.3, Dart 3.14.3, `flutter_bloc`, `equatable`, Style 1B design tokens (`mobile/lib/theme/app_tokens.dart`).

**Spec:** [docs/superpowers/specs/2026-12-13-bonkuin-monthly-report-design.md](../specs/2026-12-13-bonkuin-monthly-report-design.md)

## Global Constraints

- Nominal uang tetap bertipe `int` (Rupiah penuh, tanpa `double` untuk nilai uang).
- Semua teks nominal Rupiah dan angka metrik wajib memakai `AppTypography.amountStyle` (`FontFeature.tabularFigures()`).
- Semua warna, spacing, radius, dan durasi wajib berasal dari `mobile/lib/theme/app_tokens.dart` (0 hardcoded `Color(0x...)` di luar `app_tokens.dart`).
- Dilarang memakai karakter em dash pada copy UI atau teks aplikasi.
- Komponen bar non-teks memenuhi kontras WCAG AA (`>= 3.0:1`): rank #1 menggunakan `AppColors.accentPressed` (`#0284C7`) di atas `AppColors.surfaceMuted` (`#F1F5F9`), kategori lain menggunakan `AppColors.inkMuted` (`#64748B`).
- Hormati `MediaQuery.disableAnimationsOf(context)` (lebar bar instan tanpa animasi saat reduced motion aktif).
- Pecah file widget hingga `<= ~150` baris agar mudah diaudit.

## Review Focus

1. Empty list (`expenses == []`) atau semua transaksi bernilai `0`: `calculateMonthlyReport` mengembalikan `totalAmount = 0`, `topCategories = []`, semua `percent = 0`, `fraction = 0.0` tanpa error pembagian nol (`NaN`/`Infinity`), dan `HomeScreen` tidak menampilkan kartu saat `empty`/`loading`/`error`.
2. Seri kategori tertinggi (misal `Makan` Rp 25.000 dan `Ngopi` Rp 25.000): `topCategories` memuat semua kategori yang mencapai `maxAmount` (urut enum `ExpenseCategory.values`), dan kartu menampilkan teks `"Paling banyak (seri): Makan, Ngopi · Rp 25.000"`.
3. Pembulatan persentase pada pembagian tidak genap (misal 3 kategori masing-masing Rp 10.000, atau 1 Rp vs 99.999 Rp): alokasi largest-remainder menjamin `sum(percent) == 100` selama `totalAmount > 0`, sementara kategori bernilai `0` tetap `0%` dan kategori bernilai positif selalu di `[0, 100]`.
4. Kategori bernilai sama di urutan bawah & input nominal negatif defensif: pengurutan selalu stabil (`amount` DESC, lalu `category.index` ASC) dan nominal negatif di-clamp ke `0`.
5. Responsivitas pada viewport `360x640`, `TextScaler.linear(1.3)`, `disableAnimations: true`, dan nominal panjang (`Rp 99.999.999` / banyak transaksi): nol `RenderFlex overflow` dan kartu otomatis berubah saat tambah catatan, simpan `Split Bill`, pindah bulan, atau swipe hapus.

---

### Task 1: Monthly Report Domain Aggregator (`mobile/lib/utils/monthly_report.dart`)

**Files:**
- Create: `mobile/lib/utils/monthly_report.dart`
- Test: `mobile/test/utils/monthly_report_test.dart`

**Interfaces:**
- Consumes: `ExpenseCategory`, `ExpenseModel` from `package:bonkuin/data/models/expense_model.dart`
- Produces:
  - `class MonthlyCategoryShare extends Equatable` (`category`, `amount`, `count`, `percent`, `fraction`)
  - `class MonthlyReportSummary extends Equatable` (`totalAmount`, `transactionCount`, `categories`, `topCategories`, `bool get isTopTied`)
  - `MonthlyReportSummary calculateMonthlyReport(List<ExpenseModel> expenses)`

- [x] **Step 1: Write failing unit tests in `mobile/test/utils/monthly_report_test.dart`**

Write tests covering:
1. Empty list and zero-amount expenses return `totalAmount == 0`, `topCategories.isEmpty`, all 4 categories present with `percent == 0`, `fraction == 0.0`, and no `NaN`.
2. Aggregates amounts & counts per category, sorts largest `amount` first (breaking equal-amount ties by `ExpenseCategory.values` index), and sets `topCategories` to the single top category.
3. Equal 3-way split (`10000`, `10000`, `10000`) distributes `percent` via largest-remainder to `[34, 33, 33, 0]` so `sum(percent) == 100`.
4. Tied top categories (`Makan` 25000, `Ngopi` 25000, `Transport` 10000) expose both `Makan` and `Ngopi` in `topCategories` and `isTopTied == true`.
5. Defensive clamping treats negative `expense.amount` as `0`.

- [x] **Step 2: Run test to verify it fails**

Run inside `mobile`: `flutter test test/utils/monthly_report_test.dart`
Expected: FAIL because `package:bonkuin/utils/monthly_report.dart` does not exist yet.

- [x] **Step 3: Implement `calculateMonthlyReport` and immutable result models in `mobile/lib/utils/monthly_report.dart`**

Sum sanitized amounts (`amount < 0 ? 0 : amount`) and item counts per `ExpenseCategory`, sort entries by `amount` DESC then `category.index` ASC, allocate integer `percent` across non-zero categories via largest fractional remainder (floor + distribute remaining percentage points to highest remainders, breaking ties by sorted order), compute `fraction = totalAmount == 0 ? 0.0 : amount / totalAmount`, and collect `topCategories` where `totalAmount > 0 && amount == maxAmount`.

- [x] **Step 4: Run `flutter analyze` and `flutter test test/utils/monthly_report_test.dart`**

Run inside `mobile`: `flutter analyze; flutter test test/utils/monthly_report_test.dart`
Expected: `No issues found!` and `5/5` tests passed.

---

### Task 2: `MonthlyReportCard` Widget & `HomeScreen` Integration

**Files:**
- Create: `mobile/lib/features/home/widgets/monthly_report_card.dart`
- Modify: `mobile/lib/features/home/home_screen.dart:111-126`
- Modify: `mobile/test/features/home/home_screen_test.dart`
- Modify: `mobile/test/widget_test.dart`

**Interfaces:**
- Consumes: `calculateMonthlyReport`, `MonthlyReportSummary`, `MonthlyCategoryShare` (`package:bonkuin/utils/monthly_report.dart`); `RupiahFormatter.format`; `AppColors`, `AppSpacing`, `AppRadius`, `AppDurations`, `AppTypography`; `SketchSurface`, `ReceiptPerforationDivider`
- Produces: `class MonthlyReportCard extends StatelessWidget` (`const MonthlyReportCard({super.key, required this.summary})`) rendered inside `HomeScreen` only when `state.status == HomeStatus.loaded && state.expenses.isNotEmpty`

- [x] **Step 1: Write failing widget & E2E integration tests**

In `mobile/test/features/home/home_screen_test.dart`, add widget tests asserting:
1. `MonthlyReportCard` renders `'report keluar'`, transaction count badge `'3 transaksi'`, top category highlight `'Paling banyak di Ngopi · Rp 50.000 (50%)'`, and all 4 categories ordered largest to smallest on `HomeScreen`, and updates immediately after swipe-deleting an expense.
2. Tied top spending renders `'Paling banyak (seri): Makan, Ngopi · Rp 25.000'`.
3. `MonthlyReportCard` stays hidden on `HomeStatus.empty` and `HomeStatus.error`.
4. `MonthlyReportCard` renders cleanly without `RenderFlex overflow` at `360x640`, `TextScaler.linear(1.3)`, `disableAnimations: true`, and large Rupiah figures (`99999999`).

In `mobile/test/widget_test.dart` (`End-to-end flow`), add assertions on `HomeScreen` after saving the `Ngopi` (`25.000`) and `Split Bill` (`15.000`) expenses verifying `'report keluar'` and `'Paling banyak di Ngopi · Rp 25.000 (63%)'` appear immediately.

- [x] **Step 2: Run tests to verify they fail**

Run inside `mobile`: `flutter test test/features/home/home_screen_test.dart test/widget_test.dart`
Expected: FAIL because `MonthlyReportCard` is not built or wired into `HomeScreen` yet.

- [x] **Step 3: Implement `MonthlyReportCard` (`<= 150` lines) and wire it into `HomeScreen`**

Build `MonthlyReportCard` inside `mobile/lib/features/home/widgets/monthly_report_card.dart` using `SketchSurface`, header (`'report keluar'` + `'${summary.transactionCount} transaksi'`), highlight box (`AppColors.accentSoft` with `AppColors.ink` border and text), `ReceiptPerforationDivider`, and 4 ranked category rows with `LayoutBuilder` + `AnimatedContainer` (`duration: disableAnimations ? Duration.zero : AppDurations.normal`, `curve: AppDurations.curve`, fill `AppColors.accentPressed` for rank #1 when `amount > 0` and `AppColors.inkMuted` for other non-zero ranks on `AppColors.surfaceMuted` track, height `8`). Update `HomeScreen` (`home_screen.dart`) in the `HomeStatus.loaded` branch to render `MonthlyReportCard(summary: calculateMonthlyReport(state.expenses))` above `ExpenseGroupList` when `state.expenses.isNotEmpty`.

- [x] **Step 4: Run full verification and compliance audit**

Run inside `mobile`:
- `flutter analyze` -> `No issues found!`
- `flutter test -r expanded` -> `All tests passed!`
- Line-count audit verifying `monthly_report_card.dart` `<= ~150` lines
- Compliance scan verifying zero em dashes and zero hardcoded `Color(0x...)` outside `app_tokens.dart`
