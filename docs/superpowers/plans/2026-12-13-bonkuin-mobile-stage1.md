# Bonkuin Stage 1 (Mobile) Implementation Plan

> **Status per 2026-12-15:** Rencana Tahap 1 telah diselesaikan pada `38ac789`. Integrasi API dilanjutkan pada `5dff684`.
> **Cakupan checklist:** Catatan pengerjaan dan verifikasi tahap awal. Fitur serta verifikasi terbaru mengikuti [STATUS.md](../../STATUS.md). Checklist ini tidak menyatakan bahwa perbaikan setelah MVP sudah diuji atau dirilis.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build Stage 1 of the Bonkuin mobile Flutter app (`mobile/`) with `flutter_bloc`, Style 1B (`Crisp Ledger + Sketchbook Modern`), deterministic `split_calculator.dart`, and 4 interactive dummy-backed screens ready for Stage 3 backend integration.

**Architecture:** Feature-first directory structure (`app/`, `theme/`, `utils/`, `widgets/`, `data/`, `features/{auth,home,expense,split_bill}/`) where all UI state flows through `flutter_bloc` (`AuthBloc`, `HomeBloc`, `AddExpenseCubit`, `SplitBillBloc`) and reads/writes through abstract repository interfaces backed by in-memory `Fake*` repositories. Visual tokens and custom sketchbook painters live exclusively in `lib/theme/`, and every widget file stays under ~150 lines.

**Tech Stack:** Flutter 3.50.3, Dart 3.14.3, `material_ui: ^1.1.0`, `flutter_bloc: ^9.1.3`, `equatable: ^3.0.0`, `bloc_test: ^10.0.2`, `flutter_test`

**Spec:** [docs/superpowers/specs/2026-12-13-bonkuin-mobile-design.md](../specs/2026-12-13-bonkuin-mobile-design.md)

## Global Constraints

- Package name: `bonkuin`, Android Application ID: `com.kresna.bonkuin`.
- `ThemeData(useMaterial3: false)` with custom widgets; never use Material 3 default `FilledButton`, `FloatingActionButton`, or purple accents.
- All currency values are `int` (full Rupiah) and every Rupiah `TextStyle` enables `FontFeature.tabularFigures()`.
- All colors, spacing, radii, and animation durations (`150-260 ms`, `Curves.easeOutCubic`) come from `mobile/lib/theme/app_tokens.dart`.
- Palette & WCAG AA pairs: `#F7FAFC` bg, `#FFFFFF` surface, `#0F172A` primary ink, `#64748B` secondary ink, `#38BDF8` accent with `#0F172A` foreground (`8.33:1`), `#0284C7` pressed, `#EF4444` large (`>= 18sp`) expense, `#DC2626` normal (`14sp`) expense, `#10B981` positive badge fill with `#0F172A` text (`7.04:1`), `#047857` positive text on `#FFFFFF`.
- Keep every widget file at `<= ~150` lines, touch targets `>= 48x48 dp` (`>= 8 dp` gaps), zero em dash (`—`) in UI copy, and respect `MediaQuery.disableAnimationsOf(context)`, `MediaQuery.textScalerOf(context)`, `SafeArea`, and `viewInsetsOf(context)`.

## Review Focus

- `split_calculator.dart` when `itemsSubtotal == 0` with `deliveryFee > 0` or when any item has `price > 0` and empty `participants`: must return `isComplete = false`, exclude unassigned items from `itemsSubtotal`, set `grandTotal = 0` when `itemsSubtotal == 0`, hide `"Total pas"`, and disable save.
- `split_calculator.dart` rounding tie-break: when two participants share the highest subtotal, `taxDiff` and `deliveryDiff` go to the participant appearing earliest across `items` (canonical order), never UI chip insertion order, so client preview matches Stage 2/3 `POST /api/split-bills`.
- `AddExpenseSheet` keypad bounds and keyboard coexistence: tapping `0` or `000` on `0` stays `0`, entering digits beyond `999_999_999` is ignored safely, and focusing the optional note field at `360x640` scrolls cleanly above `viewInsets.bottom` with zero overflow.
- `HomeBloc` optimistic delete rollback: failing `ExpenseRepository.deleteExpense` restores the removed item in chronological order, restores `monthTotal`, and sets `actionError` with retry trigger.
- Accessibility and scaling: `360x640` viewport with `textScaler: TextScaler.linear(1.3)` and `disableAnimations: true` renders all 4 screens with zero `RenderFlex overflow` and instant state transitions.

---

### Task 1: Project Scaffold, `app_tokens.dart`, Sketch Painters, & App Shell

**Files:**
- Modify: `mobile/pubspec.yaml`
- Create: `mobile/lib/theme/app_tokens.dart`
- Create: `mobile/lib/theme/sketch_painters.dart`
- Create: `mobile/lib/widgets/sketch_pressable.dart`
- Create: `mobile/lib/widgets/sketch_surface.dart`
- Create: `mobile/lib/app/transitions.dart`
- Create: `mobile/lib/app/app.dart`
- Modify: `mobile/lib/main.dart`
- Test: `mobile/test/widget_test.dart`

**Interfaces:**
- Produces: `AppColors`, `AppSpacing`, `AppRadius`, `AppDurations`, `AppTypography`, `AppTheme.light()`, `HighlighterUnderlinePainter`, `ReceiptPerforationDivider`, `SketchReceiptMark`, `SketchPressable`, `SketchSurface`, `BonkuinTransitions.slideSheet<T>(Widget child)`, `BonkuinApp`.

- [x] **Step 1: Write failing scaffold smoke test in `mobile/test/widget_test.dart`**

Assert `BonkuinApp` renders with `Theme.of(context).useMaterial3 == false`, `#F7FAFC` scaffold background, and tabular figures helper from `AppTypography.amountStyle`.

- [x] **Step 2: Run test to verify it fails**

Run: `Set-Location mobile; flutter test test/widget_test.dart`
Expected: FAIL (`BonkuinApp` and `app_tokens.dart` do not exist yet).

- [x] **Step 3: Implement `app_tokens.dart`, `sketch_painters.dart`, `sketch_pressable.dart`, `sketch_surface.dart`, `transitions.dart`, and minimal `app.dart` + `main.dart`**

Ensure `SketchPressable` scales to `0.97` over `AppDurations.fast` (`150 ms`, `Curves.easeOutCubic`), triggers `HapticFeedback.lightImpact()`, bypasses animation when `MediaQuery.disableAnimationsOf(context)` is true, never blocks rapid taps, and keeps `>= 48 dp` min constraints where configured.

- [x] **Step 4: Run `flutter analyze` and `flutter test`**

Run: `Set-Location mobile; flutter analyze; flutter test`
Expected: `No issues found!` and `All tests passed!`.

---

### Task 2: Domain Formatters & Deterministic Split Calculator (`utils/`)

**Files:**
- Create: `mobile/lib/utils/rupiah_formatter.dart`
- Create: `mobile/lib/utils/split_calculator.dart`
- Test: `mobile/test/utils/rupiah_formatter_test.dart`
- Test: `mobile/test/utils/split_calculator_test.dart`

**Interfaces:**
- Produces:
  - `RupiahFormatter.format(int amount, {bool withPrefix = true, bool negative = false}) -> String`
  - `RupiahFormatter.formatMonthLabel(String yearMonth) -> String` (`"2026-12"` -> `"Des 2026"`)
  - `RupiahFormatter.formatGroupDate(DateTime date, {DateTime? now}) -> String` (`"Hari ini"`, `"Kemarin"`, `"12 Des 2026"`)
  - `SplitCalcItem({required String id, required String name, required int price, required List<String> participants})`
  - `SplitPersonShare({required String name, required int subtotal, required int taxShare, required int deliveryShare, required int total})`
  - `SplitCalcResult({required int itemsSubtotal, required int totalTax, required int deliveryFee, required int grandTotal, required List<SplitPersonShare> perPerson, required bool isComplete, required Set<String> unassignedItemIds})`
  - `calculateSplitBill({required List<SplitCalcItem> items, required double taxPercent, required int deliveryFee, List<String> knownParticipants = const []}) -> SplitCalcResult`

- [x] **Step 1: Write failing tests in `rupiah_formatter_test.dart` and `split_calculator_test.dart`**

Cover: Rupiah thousand separators (`Rp 0`, `Rp 25.000`, `-Rp 1.250.000`), month/date Indonesian formatting, even split, remainder `1-2 Rp` item split (`Rp 10.000 / 3`), proportional tax & delivery rounding where sum matches `grandTotal`, tie-break choosing first participant in `items` order (not `knownParticipants` order), duplicate names inside one item, `itemsSubtotal == 0` with `deliveryFee > 0` (`isComplete == false`, `grandTotal == 0`), and item with `price > 0` and empty `participants` (`isComplete == false`, `unassignedItemIds` populated, excluded from `itemsSubtotal`).

- [x] **Step 2: Run tests to verify they fail**

Run: `Set-Location mobile; flutter test test/utils/`
Expected: FAIL (`rupiah_formatter.dart` and `split_calculator.dart` missing).

- [x] **Step 3: Implement `rupiah_formatter.dart` and `split_calculator.dart`**

Follow spec §8 verbatim including canonical `items` first-appearance tie-breaking and negative-adjustment safety guard.

- [x] **Step 4: Run `flutter analyze` and `flutter test`**

Run: `Set-Location mobile; flutter analyze; flutter test`
Expected: PASS across all tests with zero analyzer warnings.

---

### Task 3: Data Models & Repository Contracts + Fake Implementations (`data/`)

**Files:**
- Create: `mobile/lib/data/models/user_model.dart`
- Create: `mobile/lib/data/models/expense_model.dart`
- Create: `mobile/lib/data/models/split_bill_model.dart`
- Create: `mobile/lib/data/repositories/auth_repository.dart`
- Create: `mobile/lib/data/repositories/expense_repository.dart`
- Create: `mobile/lib/data/repositories/split_bill_repository.dart`
- Create: `mobile/lib/data/repositories/fake/fake_auth_repository.dart`
- Create: `mobile/lib/data/repositories/fake/fake_expense_repository.dart`
- Create: `mobile/lib/data/repositories/fake/fake_split_bill_repository.dart`
- Test: `mobile/test/data/fake_repositories_test.dart`

**Interfaces:**
- Consumes: `calculateSplitBill` from Task 2.
- Produces: `ExpenseCategory`, `ExpenseSource`, `UserModel`, `ExpenseModel`, `SplitBillItemInput`, `SaveSplitBillInput`, `SplitBillSaveResponse`, `AuthRepository`, `ExpenseRepository`, `SplitBillRepository`, `FakeAuthRepository`, `FakeExpenseRepository`, `FakeSplitBillRepository`.

- [x] **Step 1: Write failing repository contract tests in `fake_repositories_test.dart`**

Test: login rejects short password or invalid email and succeeds for valid credentials, `FakeExpenseRepository` seeds dummy data for current month (`YYYY-MM`), filters by `YYYY-MM`, creates and deletes expenses (including simulated delete failure flag for optimistic rollback tests), and `FakeSplitBillRepository.saveSplitBill` inserts a `source == ExpenseSource.splitBill` expense (`category: makan`, default title `"Split Bill"`) into shared `FakeExpenseRepository` when `saveMyShare == true`.

- [x] **Step 2: Run test to verify it fails**

Run: `Set-Location mobile; flutter test test/data/fake_repositories_test.dart`
Expected: FAIL.

- [x] **Step 3: Implement models, abstract repositories, and fake implementations**

Keep dummy data strictly realistic Indonesian daily expenses (`Kopi susu`, `Ayam bakar`, `Ojek online`, etc.) labeled cleanly inside fake repository seed.

- [x] **Step 4: Run `flutter analyze` and `flutter test`**

Run: `Set-Location mobile; flutter analyze; flutter test`
Expected: PASS.

---

### Task 4: `AuthBloc` & `LoginScreen` (`features/auth/`)

**Files:**
- Create: `mobile/lib/features/auth/bloc/auth_event.dart`
- Create: `mobile/lib/features/auth/bloc/auth_state.dart`
- Create: `mobile/lib/features/auth/bloc/auth_bloc.dart`
- Create: `mobile/lib/features/auth/widgets/login_brand_header.dart`
- Create: `mobile/lib/features/auth/widgets/login_form.dart`
- Create: `mobile/lib/features/auth/login_screen.dart`
- Modify: `mobile/lib/app/app.dart`
- Test: `mobile/test/features/auth/auth_bloc_test.dart`
- Test: `mobile/test/features/auth/login_screen_test.dart`

**Interfaces:**
- Consumes: `AuthRepository`, `UserModel`, `AppColors`, `AppSpacing`, `SketchPressable`, `SketchSurface`, `SketchReceiptMark`.
- Produces: `AuthBloc` (`AuthStarted`, `AuthLoginRequested`, `AuthLogoutRequested`), `AuthState` (`AuthInitial`, `AuthLoading`, `AuthAuthenticated(user)`, `AuthUnauthenticated(errorMessage?)`), `LoginScreen`.

- [x] **Step 1: Write failing `AuthBloc` & `LoginScreen` tests**

Verify: invalid email/empty password shows inline field error without calling repository; valid submit enters `AuthLoading` then `AuthAuthenticated`; failed repository login emits `AuthUnauthenticated(errorMessage)` and renders inline error banner; password visibility toggle works; `"Isi akun demo"` helper fills demo credentials and submits cleanly.

- [x] **Step 2: Run tests to verify failure**

Run: `Set-Location mobile; flutter test test/features/auth/`
Expected: FAIL.

- [x] **Step 3: Implement `AuthBloc`, `LoginBrandHeader`, `LoginForm`, and `LoginScreen` (each widget `<= 150` lines), wire root auth routing in `app.dart`**

Ensure visible field labels above inputs, password paste allowed, `SingleChildScrollView` + `SafeArea` for small screens when keyboard opens.

- [x] **Step 4: Run `flutter analyze` and `flutter test`**

Run: `Set-Location mobile; flutter analyze; flutter test`
Expected: PASS.

---

### Task 5: `HomeBloc` & `HomeScreen` (`features/home/`)

**Files:**
- Create: `mobile/lib/features/home/bloc/home_event.dart`
- Create: `mobile/lib/features/home/bloc/home_state.dart`
- Create: `mobile/lib/features/home/bloc/home_bloc.dart`
- Create: `mobile/lib/features/home/widgets/home_top_bar.dart`
- Create: `mobile/lib/features/home/widgets/monthly_summary_header.dart`
- Create: `mobile/lib/features/home/widgets/quick_action_row.dart`
- Create: `mobile/lib/features/home/widgets/expense_group_list.dart`
- Create: `mobile/lib/features/home/widgets/expense_row.dart`
- Create: `mobile/lib/features/home/widgets/home_feedback_states.dart`
- Create: `mobile/lib/features/home/home_screen.dart`
- Modify: `mobile/lib/app/app.dart`
- Test: `mobile/test/features/home/home_bloc_test.dart`
- Test: `mobile/test/features/home/home_screen_test.dart`

**Interfaces:**
- Consumes: `ExpenseRepository`, `ExpenseModel`, `RupiahFormatter`, `AppColors`, `HighlighterUnderlinePainter`, `ReceiptPerforationDivider`, `SketchPressable`, `SketchSurface`.
- Produces: `HomeBloc` (`HomeStarted`, `HomeMonthChanged`, `HomeRefreshed`, `HomeExpenseAdded`, `HomeExpenseDeleted`, `HomeErrorDismissed`), `HomeState`, `HomeScreen`.

- [x] **Step 1: Write failing `HomeBloc` & `HomeScreen` tests**

Verify: loads expenses & computes `monthTotal`; empty month renders `"Belum ada catatan di bulan ini"` + CTA; repository error renders cause & `"Muat Ulang"` button; swipe-left `Dismissible` optimistically removes item and updates `monthTotal`, and rolls back item + shows error banner with retry when `deleteExpense` throws; month switch updates `selectedMonth` and reloads.

- [x] **Step 2: Run tests to verify failure**

Run: `Set-Location mobile; flutter test test/features/home/`
Expected: FAIL.

- [x] **Step 3: Implement `HomeBloc` and modular `HomeScreen` widgets (each `<= 150` lines)**

Use asymmetric layout: left-aligned `32sp` bold `tabularFigures()` monthly total with `TweenAnimationBuilder<int>` (`220 ms`, `Curves.easeOutCubic`) + `HighlighterUnderlinePainter`, and asymmetric quick actions (`+ Catat` `flex: 3` `#38BDF8`, `Split Bill` `flex: 2` `#FFFFFF`).

- [x] **Step 4: Run `flutter analyze` and `flutter test`**

Run: `Set-Location mobile; flutter analyze; flutter test`
Expected: PASS.

---

### Task 6: `AddExpenseCubit` & `AddExpenseSheet` (`features/expense/`)

**Files:**
- Create: `mobile/lib/features/expense/cubit/add_expense_state.dart`
- Create: `mobile/lib/features/expense/cubit/add_expense_cubit.dart`
- Create: `mobile/lib/features/expense/widgets/amount_display.dart`
- Create: `mobile/lib/features/expense/widgets/category_chips.dart`
- Create: `mobile/lib/features/expense/widgets/custom_keypad.dart`
- Create: `mobile/lib/features/expense/add_expense_sheet.dart`
- Modify: `mobile/lib/features/home/home_screen.dart`
- Test: `mobile/test/features/expense/add_expense_cubit_test.dart`
- Test: `mobile/test/features/expense/add_expense_sheet_test.dart`

**Interfaces:**
- Consumes: `ExpenseRepository`, `ExpenseModel`, `ExpenseCategory`, `RupiahFormatter`, `SketchPressable`, `AppColors`, `AppDurations`.
- Produces: `AddExpenseCubit`, `AddExpenseSheet.show(BuildContext context, {required ExpenseRepository repository}) -> Future<ExpenseModel?>`.

- [x] **Step 1: Write failing `AddExpenseCubit` & `AddExpenseSheet` tests**

Verify: keypad digits append cleanly (`2`, `5`, `000` -> `25000`), leading `0`/`000` on `0` stays `0`, max `999999999` clamp, backspace divides by 10, category selection defaults to `Makan` and switches to `Ngopi`/`Transport`/`Lainnya`, save button disabled at `0`, tapping `+ Catat` on `HomeScreen` opens sheet, entering `25000` + `Ngopi` + `"Kopi susu"` + `Simpan Pengeluaran` returns created `ExpenseModel` and updates `HomeScreen`.

- [x] **Step 2: Run tests to verify failure**

Run: `Set-Location mobile; flutter test test/features/expense/`
Expected: FAIL.

- [x] **Step 3: Implement `AddExpenseCubit`, sheet widgets (`<= 150` lines each), and wire `+ Catat` on `HomeScreen`**

Handle `MediaQuery.viewInsetsOf(context).bottom` with safe scroll so focusing the note `TextField` never overflows on small screens.

- [x] **Step 4: Run `flutter analyze` and `flutter test`**

Run: `Set-Location mobile; flutter analyze; flutter test`
Expected: PASS.

---

### Task 7: `SplitBillBloc` & `SplitBillScreen` (`features/split_bill/`)

**Files:**
- Create: `mobile/lib/features/split_bill/bloc/split_bill_event.dart`
- Create: `mobile/lib/features/split_bill/bloc/split_bill_state.dart`
- Create: `mobile/lib/features/split_bill/bloc/split_bill_bloc.dart`
- Create: `mobile/lib/features/split_bill/widgets/participant_section.dart`
- Create: `mobile/lib/features/split_bill/widgets/bill_item_card.dart`
- Create: `mobile/lib/features/split_bill/widgets/charges_section.dart`
- Create: `mobile/lib/features/split_bill/widgets/share_summary_card.dart`
- Create: `mobile/lib/features/split_bill/widgets/split_bill_bottom_bar.dart`
- Create: `mobile/lib/features/split_bill/split_bill_screen.dart`
- Modify: `mobile/lib/features/home/home_screen.dart`
- Test: `mobile/test/features/split_bill/split_bill_bloc_test.dart`
- Test: `mobile/test/features/split_bill/split_bill_screen_test.dart`

**Interfaces:**
- Consumes: `SplitBillRepository`, `calculateSplitBill`, `SplitBillResult`/`SplitCalcResult`, `RupiahFormatter`, `ReceiptPerforationDivider`, `SketchPressable`, `SketchSurface`.
- Produces: `SplitBillBloc`, `SplitBillScreen.push(BuildContext context, {required SplitBillRepository repository}) -> Future<ExpenseModel?>`.

- [x] **Step 1: Write failing `SplitBillBloc` & `SplitBillScreen` tests**

Verify: adding/removing friends & switching `myName` (`Porsiku`), adding items with participant toggles, inline warning & hidden `"Total pas"` when `price > 0` item has empty participants, live calculation updates with `taxPercent` & `deliveryFee`, `saveMyShare` toggle switching button text between `Simpan Porsiku` and `Simpan Split Bill`, saving keeps user on `SplitBillScreen` with confirmation banner + `"Kembali ke Beranda"` button and prevents double-submit until draft changes, and returning passes created `ExpenseModel` back to `HomeBloc`.

- [x] **Step 2: Run tests to verify failure**

Run: `Set-Location mobile; flutter test test/features/split_bill/`
Expected: FAIL.

- [x] **Step 3: Implement `SplitBillBloc` and modular `SplitBillScreen` widgets (`<= 150` lines each), wire `Split Bill` button in `HomeScreen`**

- [x] **Step 4: Run `flutter analyze` and `flutter test`**

Run: `Set-Location mobile; flutter analyze; flutter test`
Expected: PASS.

---

### Task 8: Final Layout Resilience, Line-Count Audit, & Full Verification

**Files:**
- Modify: `mobile/test/widget_test.dart` (add end-to-end flow + `360x640` / `textScaler 1.3x` / `disableAnimations` checks)

- [x] **Step 1: Add layout & accessibility stress tests (`360x640`, `TextScaler.linear(1.3)`, `disableAnimations: true`) across all 4 screens**

- [x] **Step 2: Audit file sizes (`<= ~150` lines per widget file), copy (no `—`), and token compliance (no hardcoded raw hex outside `app_tokens.dart`)**

- [x] **Step 3: Run full verification**

Run: `Set-Location mobile; flutter analyze; flutter test`
Expected: `No issues found!` and every unit, BLoC, and widget test passes with zero overflow or warnings.
