# Bonkuin Stage 1 (Mobile) Design Specification

> **Status:** Implementasi Tahap 1 selesai pada `38ac789`, integrasi API selesai pada `5dff684`.
> **Cakupan dokumen:** Arsip desain awal. Perbaikan sampai `da741d9`, pekerjaan yang belum selesai, dan status penerapan dicatat dalam [STATUS.md](../../STATUS.md), diperbarui `2026-12-15`.
> **Target:** Tahap 1 (`mobile/` : Flutter + `flutter_bloc` + dummy repositories)
> **Sumber utama:** [prd.md](../../../prd.md)

## 1. Intent & Why

**Bonkuin** adalah aplikasi mobile pribadi berbahasa Indonesia untuk mencatat pengeluaran harian dalam `< 5` detik dan menghitung *split bill* proporsional saat makan bersama teman (termasuk pajak persen dan ongkir).

Tahap 1 berfokus membangun fondasi UI kustom (`ThemeData(useMaterial3: false)`), token desain terpusat, mesin hitung *split bill* beserta unit test-nya, serta 4 layar interaktif dengan `flutter_bloc` dan data dummy yang rapi—siap disambungkan ke backend Next.js + Neon di Tahap 3 tanpa membongkar UI maupun BLoC.

## 2. Goals, Non-Goals, & Anti-Goals

### Goals
* Mengimplementasikan `mobile/lib/theme/app_tokens.dart` sebagai satu-satunya sumber kebenaran warna, tipografi, radius, spacing, dan durasi animasi.
* Mengimplementasikan `mobile/lib/utils/split_calculator.dart` (berbasis `int` Rupiah penuh) beserta unit test komprehensif untuk pembagian proporsional dan alokasi selisih pembulatan deterministik.
* Menyediakan 4 layar utama (`LoginScreen`, `HomeScreen`, `AddExpenseSheet`, `SplitBillScreen`) dengan mikro-interaksi responsif (`150–260 ms`, `Curves.easeOutCubic`) dan seluruh state UI (normal, loading, empty, error).
* Memisahkan sumber data melalui antarmuka Repository (`Fake*` di Tahap 1, `Remote*` di Tahap 3) dan menjaga setiap file widget `<= ~150` baris.

### Non-Goals (Tahap 1)
* Koneksi HTTP ke Vercel, penyimpanan token di `flutter_secure_storage`, dan penanganan *cold-start* database (dikerjakan di Tahap 3 setelah backend Tahap 2 siap).
* Fitur di luar PRD: multi-mata uang, OCR struk, upload foto struk, sinkronisasi bank, *dark/light theme switcher*, registrasi akun baru, atau dashboard web.

### Anti-Goals
* **Material 3 default:** Jangan memakai komponen default M3 (`FilledButton`, `FloatingActionButton`, `Card` elevasi default, atau warna ungu).
* **Handwriting berlebihan:** Jangan memakai font tulisan tangan untuk angka Rupiah, daftar transaksi, atau keypad angka.
* **Shadow kabur & dekorasi berlebih:** Jangan memakai *drop shadow* kabur tebal atau animasi looping tanpa pemicu.

## 3. Constraints

* **Platform & ID:** Flutter / Dart, package `bonkuin`, Android Application ID `com.kresna.bonkuin`.
* **State Management:** `flutter_bloc` secara konsisten (tidak dicampur `riverpod`).
* **Tipe Nominal:** Seluruh nominal uang bertipe `int` (Rupiah penuh, tanpa `double` untuk nilai uang akhir).
* **Tipografi Angka:** `FontFeature.tabularFigures()` wajib aktif pada setiap teks nominal Rupiah.
* **Aksesibilitas & Mobile:**
  * Kontras teks memenuhi WCAG AA (`>= 4.5:1` teks normal, `>= 3.0:1` teks besar `>= 18sp` / komponen non-teks).
  * Touch target minimal `48x48 dp` dengan jarak antar tombol/chip minimal `8 dp`.
  * Hormati `MediaQuery.disableAnimationsOf(context)` (nonaktifkan/ringkaskan animasi jika *reduced motion* aktif), `MediaQuery.textScalerOf(context)`, `SafeArea`, dan `MediaQuery.viewInsetsOf(context)` saat keyboard muncul.
  * Dilarang memakai karakter em dash (`—`) pada teks antarmuka.
* **Batasan Ukuran File:** Widget dipecah menjadi komponen kecil dengan target maksimal `~150` baris per file.

## 4. Approaches Considered & Selected

### A. Arah Visual (`Style 1B: Crisp Ledger + Sketchbook Modern`)
* **Opsi yang dipertimbangkan:**
  1. **1A Crisp Ledger Murni:** Border datar `1px #E2E8F0`, sangat minimal dan bersih, namun karakter personalnya lebih netral.
  2. **1B Crisp Ledger + Sketchbook Modern (Dipilih):** Menggabungkan struktur angka yang presisi dengan motif buku bon modern (`ENERGY 2 / RHYTHM 3 / MOTION 2`).
* **Keputusan desain 1B:**
  * Angka nominal, tombol aksi, daftar transaksi, dan keypad memakai sans-serif modern (`Plus Jakarta Sans` atau fallback sistem sans Android `Roboto`) dengan `tabularFigures()`.
  * Nuansa *sketchbook / tulisan tangan* dibatasi sebagai *identity motif* pada: wordmark `bonkuin`, sub-label catatan kecil (`"catatan keluar bulan ini"`, `"hari ini"`, `"tulis nominal"`), coretan stabilo `#38BDF8` di bawah total bulan (`CustomPainter`), dan garis pemisah putus-putus ala sobekan bon (`1.5px` dashed `#CBD5E1`).
  * Kartu utama & tombol utama memakai border tinta `1.5px #0F172A` dengan *hard-edge offset* solid `Offset(2, 2)` (`#CBD5E1` untuk kartu/sekunder, `#0F172A` untuk tombol utama `+ Catat`, tanpa *blur* shadow tebal).

### B. Scaffolding (`Feature-first + Repository Boundary`)
* **Opsi yang dipertimbangkan:**
  1. **Layer-first datar (`models/`, `blocs/`, `screens/`, `widgets/`):** Folder lebih sedikit di awal, namun folder `widgets/` cepat penuh dan batas data dummy vs remote mudah bocor.
  2. **Feature-first + Repository Boundary (Dipilih):** Memisahkan `app/`, `theme/`, `utils/`, `data/` (model + interface repository + implementasi `fake/`), `widgets/` bersama, dan `features/{auth,home,expense,split_bill}/` (tiap fitur memiliki `bloc/` atau `cubit/`, screen utama, dan sub-folder `widgets/`).

## 5. Design System Tokens (`mobile/lib/theme/app_tokens.dart`)

### Warna & Pasangan Kontras Terverifikasi
* `background`: `#F7FAFC`
* `surface`: `#FFFFFF`
* `surfaceMuted`: `#F1F5F9`
* `ink`: `#0F172A` (teks utama; `17.03:1` di `background`, `17.85:1` di `surface`)
* `inkMuted`: `#64748B` (teks sekunder; `4.54:1` di `background`, `4.76:1` di `surface`)
* `borderSubtle`: `#E2E8F0`
* `sketchOffsetMuted`: `#CBD5E1`
* `accent`: `#38BDF8`, `accentPressed`: `#0284C7`, `accentSoft`: `#E0F2FE`
  * Teks di atas `accent` (`#38BDF8`) **wajib `#0F172A`** (`8.33:1`), bukan `#FFFFFF` (`2.14:1` — gagal AA).
  * Saat pressed (`#0284C7`), teks `#0F172A` (`4.36:1`) pada label tombol `15sp` bold tetap lolos WCAG large text (`>= 3.0:1`) dan mencegah kedipan perubahan warna teks.
* `expenseLarge`: `#EF4444` (hanya dipakai pada nominal besar `>= 18sp` bold -> `3.76:1`, lolos `>= 3.0:1`).
* `expenseText`: `#DC2626` (dipakai pada nominal baris daftar `14sp` -> `4.83:1` di `#FFFFFF`, lolos `>= 4.5:1`).
* `positiveFill`: `#10B981` (hanya sebagai background badge/indikator berteks `#0F172A` -> `7.04:1`).
* `positiveText`: `#047857` (dipakai jika teks positif berada di atas `#FFFFFF` -> `5.48:1`).

### Spacing, Radius, & Motion Tokens
* **Spacing:** `xs = 4`, `sm = 8`, `md = 12`, `lg = 16`, `xl = 20`, `xxl = 28`.
* **Radius:** `sm = 8` (chip, keypad key, badge), `md = 12` (kartu, input, tombol aksi), `lg = 20` (bottom sheet top corners).
* **Motion:**
  * `fast = Duration(milliseconds: 150)` (tekan tombol skala `0.97` + `HapticFeedback.lightImpact()`)
  * `normal = Duration(milliseconds: 220)` (transisi buka sheet/layar, perubahan angka total bulanan)
  * `dismiss = Duration(milliseconds: 240)` (animasi menyusut tinggi baris transaksi `Dismissible`)
  * `curve = Curves.easeOutCubic`

### Custom Painters (`mobile/lib/theme/sketch_painters.dart`)
* `HighlighterUnderlinePainter`: menggambar sapuan garis stabilo `#38BDF8` (opacity `0.55`, ketebalan proporsional `6–8 dp`) di belakang tepi bawah teks total pengeluaran bulanan.
* `ReceiptPerforationDivider`: garis putus-putus horizontal `#CBD5E1` (`dashWidth = 5`, `dashSpace = 4`, `strokeWidth = 1.5`).
* `SketchReceiptMark`: logo vektor struk minimalis bertinta `#0F172A` dengan aksen `#38BDF8` (pengganti aset logo eksternal; tanpa emoji).

## 6. Architecture & File Map (`mobile/`)

```text
mobile/
  pubspec.yaml
  lib/
    main.dart
    app/
      app.dart
      transitions.dart
    theme/
      app_tokens.dart
      sketch_painters.dart
    utils/
      rupiah_formatter.dart
      split_calculator.dart
    widgets/
      sketch_pressable.dart
      sketch_surface.dart
    data/
      models/
        user_model.dart
        expense_model.dart
        split_bill_model.dart
      repositories/
        auth_repository.dart
        expense_repository.dart
        split_bill_repository.dart
        fake/
          fake_auth_repository.dart
          fake_expense_repository.dart
          fake_split_bill_repository.dart
    features/
      auth/
        bloc/ (auth_bloc.dart, auth_event.dart, auth_state.dart)
        login_screen.dart
        widgets/ (login_brand_header.dart, login_form.dart)
      home/
        bloc/ (home_bloc.dart, home_event.dart, home_state.dart)
        home_screen.dart
        widgets/
          home_top_bar.dart
          monthly_summary_header.dart
          quick_action_row.dart
          expense_group_list.dart
          expense_row.dart
          home_feedback_states.dart
      expense/
        cubit/ (add_expense_cubit.dart, add_expense_state.dart)
        add_expense_sheet.dart
        widgets/
          amount_display.dart
          category_chips.dart
          custom_keypad.dart
      split_bill/
        bloc/ (split_bill_bloc.dart, split_bill_event.dart, split_bill_state.dart)
        split_bill_screen.dart
        widgets/
          participant_section.dart
          bill_item_card.dart
          charges_section.dart
          share_summary_card.dart
  test/
    utils/split_calculator_test.dart
    utils/rupiah_formatter_test.dart
    features/home/home_bloc_test.dart
    features/split_bill/split_bill_bloc_test.dart
    widget_test.dart
```

## 7. Data Models, Repositories, & BLoC Contracts

### Models (`mobile/lib/data/models/`)
* `ExpenseCategory` enum: `makan('Makan')`, `ngopi('Ngopi')`, `transport('Transport')`, `lainnya('Lainnya')`.
* `ExpenseSource` enum: `manual('manual')`, `splitBill('split_bill')`.
* `UserModel`: `id (int)`, `name (String)`, `email (String)`.
* `ExpenseModel`: `id (int)`, `amount (int)`, `category (ExpenseCategory)`, `note (String?)`, `spentAt (DateTime — date-only local)`, `source (ExpenseSource)`.
* `SplitBillItemInput`: `id (String)`, `name (String)`, `price (int)`, `participants (List<String>)`.
* `PersonShare`: `name (String)`, `subtotal (int)`, `taxShare (int)`, `deliveryShare (int)`, `total (int)`.
* `SplitBillResult`: `itemsSubtotal (int)`, `totalTax (int)`, `deliveryFee (int)`, `grandTotal (int)`, `perPerson (List<PersonShare>)`, `isComplete (bool)`, `unassignedItemIds (Set<String>)`.
* `SaveSplitBillInput`: `title (String)`, `taxPercent (double)`, `deliveryFee (int)`, `myName (String)`, `saveMyShare (bool)`, `items (List<SplitBillItemInput>)` (tetap identik dengan kontrak `POST /api/split-bills` di PRD).

### Repository Interfaces
* `AuthRepository`:
  * `Future<UserModel?> currentUser()`
  * `Future<UserModel> login({required String email, required String password})`
  * `Future<void> logout()`
  * *(Fake implementation di Tahap 1 menerima kredensial valid format email + password `>= 4` karakter, atau akun demo default untuk kemudahan uji coba lokal; `FakeAuthRepository` juga dapat dikonfigurasi melempar error di unit/widget test).*
* `ExpenseRepository`:
  * `Future<List<ExpenseModel>> fetchByMonth(String yearMonth)` (`YYYY-MM`, diurutkan terbaru ke terlama)
  * `Future<ExpenseModel> createExpense({required int amount, required ExpenseCategory category, String? note, required DateTime spentAt, ExpenseSource source = ExpenseSource.manual})`
  * `Future<void> deleteExpense(int id)`
* `SplitBillRepository`:
  * `Future<SplitBillSaveResponse> saveSplitBill(SaveSplitBillInput input)` — menghitung `SplitBillResult`, dan bila `saveMyShare == true` dan porsi `myName > 0`, otomatis menambahkan transaksi ke `ExpenseRepository` (di Tahap 1 berbagi instance `FakeExpenseRepository`) dengan `source: ExpenseSource.splitBill`, `category: ExpenseCategory.makan`, `note: title.trim().isEmpty ? 'Split Bill' : title.trim()`, dan `spentAt: DateTime.now()`.

### BLoC / Cubit Responsibilities
* `AuthBloc`: mengelola status `AuthInitial`, `AuthAuthenticated(user)`, `AuthLoading`, `AuthUnauthenticated(errorMessage?)`.
* `HomeBloc`:
  * State: `selectedMonth (String YYYY-MM)`, `status (initial | loading | loaded | empty | error)`, `expenses (List<ExpenseModel>)`, `monthTotal (int)`, `actionError (String?)`, `isMutating (bool)`.
  * Events: `HomeStarted`, `HomeMonthChanged(String month)`, `HomeRefreshed`, `HomeExpenseAdded(ExpenseModel)`, `HomeExpenseDeleted(ExpenseModel)` (melakukan *optimistic removal* langsung dari list dan `monthTotal`; bila `deleteExpense` gagal, mengembalikan item ke list di posisi tanggal yang benar dan memancarkan `actionError` untuk banner/snackbar + aksi coba lagi).
* `AddExpenseCubit`:
  * State: `amount (int)`, `category (ExpenseCategory)`, `note (String)`, `isSubmitting (bool)`, `errorMessage (String?)`.
  * Digit entry logic: ketuk `0–9` menggeser digit ke kiri (`amount * 10 + d`), `000` menggeser `amount * 1000`, `backspace` melakukan `amount ~/ 10`, dengan batas atas aman `999_999_999` (`Rp 999.999.999`).
* `SplitBillBloc`:
  * Mengelola judul opsional, daftar peserta (`List<String>`), penanda `myName`, daftar `SplitBillItemInput`, `taxPercent (double)`, `deliveryFee (int)`, `saveMyShare (bool, default true)`, status `hasSavedCurrentDraft (bool)`, serta **reaktif menghitung `SplitBillResult` di klien** setiap kali state berubah.
  * Perubahan input setelah tersimpan otomatis mereset `hasSavedCurrentDraft = false` agar tidak terjadi penyimpanan ganda secara tidak sengaja, sekaligus memungkinkan ubah-dan-simpan ulang jika diperlukan.
  * Menangani submit (`Simpan Porsiku` / `Simpan Split Bill`): validasi `result.isComplete == true`, `itemsSubtotal > 0`, tidak ada item `price > 0` tanpa peserta, dan jika `saveMyShare == true` maka porsi `myName` wajib `> 0`.

## 8. `split_calculator.dart` : Aturan Perhitungan & Pembulatan Deterministik

1. **Kelengkapan item & urutan peserta kanonik:**
   * Setiap item dengan `price > 0` dan `participants.isEmpty` dicatat ke `unassignedItemIds` dan membuat `isComplete = false`.
   * Untuk item berpeserta tidak kosong (`k = participants.length`), deduplikasi nama menjaga urutan kemunculan di `item.participants`.
   * **Urutan peserta kanonik (`canonicalOrder`):** ditentukan oleh **urutan kemunculan pertama di seluruh `items`** (hanya dari item yang punya peserta), lalu peserta dari `knownParticipants` yang belum ikut item ditambahkan di akhir dengan `subtotal = 0`. Dengan cara ini, pemecah seri antar peserta yang berbelanja (`subtotal > 0`) hanya bergantung pada `items` sehingga kalkulator klien, `FakeSplitBillRepository`, dan backend `POST /api/split-bills` selalu memberi hasil identik hingga 1 Rupiah tanpa menambah field baru di API.
2. **Subtotal per item:** Untuk setiap item valid (`price >= 0`, `participants.isNotEmpty`):
   * Tiap peserta menerima bagian dasar `price ~/ k`.
   * Sisa `rem = price % k` dibagikan `+1` berturut-turut kepada `rem` peserta pertama dalam `item.participants` yang sudah dideduplikasi.
   * Hasil tiap item dijumlahkan ke subtotal tiap peserta.
3. **Total pajak & grand total:**
   * `itemsSubtotal = sum(item.price)` untuk item yang memiliki peserta (`unassignedItemIds` tidak ikut dihitung dan menandai `isComplete = false`).
   * Jika `itemsSubtotal == 0`: `totalTax = 0`, `grandTotal = 0`, semua `taxShare = 0`, `deliveryShare = 0`, `total = 0`, dan `isComplete = false` (meskipun `deliveryFee > 0`).
   * Jika `itemsSubtotal > 0`:
     * `totalTax = (itemsSubtotal * taxPercent / 100.0).round()`
     * `grandTotal = itemsSubtotal + totalTax + deliveryFee`
     * `isComplete = unassignedItemIds.isEmpty`
4. **Pembagian proporsional pajak & ongkir (saat `itemsSubtotal > 0`):**
   * Hitung `rawTaxShare[i] = (totalTax * subtotal[i] / itemsSubtotal).round()` dan `rawDeliveryShare[i] = (deliveryFee * subtotal[i] / itemsSubtotal).round()`.
   * Tentukan indeks penerima koreksi pembulatan dalam `canonicalOrder`: peserta dengan `subtotal` terbesar; jika seri, pilih peserta dengan indeks terkecil pada `canonicalOrder` (kemunculan pertama di `items`).
   * `taxDiff = totalTax - sum(rawTaxShare)` dan `deliveryDiff = deliveryFee - sum(rawDeliveryShare)`.
   * Tambahkan `taxDiff` ke `taxShare` penerima koreksi dan `deliveryDiff` ke `deliveryShare` penerima koreksi (dengan pengaman: jika penyesuaian negatif melampaui nilai individu pada kasus sangat kecil, distribusikan `-1` berurutan mulai dari peserta terbesar yang nilainya `> 0` agar tidak ada komponen bernilai negatif).
5. **Invarian wajib (berlaku setiap kali `itemsSubtotal > 0` dan `unassignedItemIds.isEmpty`, diverifikasi di unit test):**
   * `sum(perPerson.map((p) => p.subtotal)) == itemsSubtotal`
   * `sum(perPerson.map((p) => p.taxShare)) == totalTax`
   * `sum(perPerson.map((p) => p.deliveryShare)) == deliveryFee`
   * Untuk setiap `p`: `p.total == p.subtotal + p.taxShare + p.deliveryShare`
   * `sum(perPerson.map((p) => p.total)) == grandTotal`

## 9. Screen Specifications & Transitions

1. **`LoginScreen`:**
   * Wordmark `bonkuin` + `SketchReceiptMark` + tagline singkat (`"Catatan pengeluaran harian & split bill."`).
   * Field `Email` dan `Password` (dengan toggle tampilkan/sembunyikan password, label terlihat jelas di atas input, mendukung autofill/paste).
   * Tombol `Masuk` (`#38BDF8`, teks `#0F172A`, tinggi `>= 48 dp`) + tombol sekunder opsional `"Isi akun demo"` (di Tahap 1 saja, dilabeli jelas untuk pratinjau dummy).
   * Validasi inline untuk email kosong/tidak valid dan password kosong, serta banner error bila autentikasi gagal.
2. **`HomeScreen`:**
   * Top bar: Wordmark `bonkuin`, pemilih bulan (`< Des 2026 >` dengan tap pada bulan membuka pemilih cepat atau panah prev/next bulan), tombol ikon `Keluar` dengan `Semantics(label: 'Keluar')` dan konfirmasi dialog ringan.
   * Summary rata kiri (asimetris): sub-label `"catatan keluar bulan ini"`, nominal total besar (`32sp` bold `tabularFigures()`, `TweenAnimationBuilder<int>` durasi `220 ms`), digarisbawahi `HighlighterUnderlinePainter`.
   * Quick action row asimetris: `+ Catat` (`flex: 3`, `#38BDF8`, border ink + offset `#0F172A`) dan `Split Bill` (`flex: 2`, `#FFFFFF`, border ink + offset `#CBD5E1`).
   * Daftar transaksi dikelompokkan per `spentAt` (`Hari ini`, `Kemarin`, atau `12 Des 2026`) dengan total harian di kanan header grup.
   * Setiap baris di dalam kartu berborder tinta dibatasi `ReceiptPerforationDivider`, mendukung geser kiri `Dismissible` dengan latar `#EF4444` + label/ikon `Hapus` + animasi menyusut `240 ms`.
   * Menangani state **Loading** (tampilan placeholder dengan keterangan `"Memuat catatan..."`), **Empty** (pesan penyebab + tombol `+ Catat sekarang`), dan **Error** (pesan gagal + tombol `Muat Ulang`), serta banner *undo/retry* saat hapus gagal.
3. **`AddExpenseSheet`:**
   * Dibuka lewat `showModalBottomSheet` / custom route dengan kurva `Curves.easeOutCubic` (`220 ms`).
   * Drag handle, label `"tulis nominal"`, tampilan angka besar (`34sp` bold `tabularFigures()`), daftar chip kategori horizontal (`Makan`, `Ngopi`, `Transport`, `Lainnya` — tinggi `>= 44 dp`), input catatan opsional (`maxLength: 80`), keypad angka kustom 4x3 (`1..9`, `000`, `0`, `Hapus`), dan tombol utama `Simpan Pengeluaran` (aktif hanya saat nominal `> 0`).
   * Bungkus konten sheet agar tetap nyaman saat keyboard sistem muncul untuk field catatan (`viewInsets.bottom` + scroll aman agar tidak overflow di layar kecil `360px`).
4. **`SplitBillScreen`:**
   * Transisi masuk dari tombol `Split Bill` (`220 ms`, `Curves.easeOutCubic`), tombol kembali standar & sistem Back berfungsi normal.
   * Bagian 1: Judul tagihan opsional + tombol/daftar chip peserta (tambah teman baru lewat field inline ringkas, tap/long-press atau ikon radio kecil untuk menandai `"Porsiku"`).
   * Bagian 2: Daftar item tagihan (`nama`, `harga`, dan pill toggle peserta yang ikut item tersebut; tampilkan peringatan inline `"Pilih minimal 1 peserta"` jika `price > 0` tetapi peserta kosong) + tombol `+ Tambah item`.
   * Bagian 3: Input `Pajak (%)` dan `Ongkir (Rp)`.
   * Bagian 4: Kartu ringkasan bon (`ReceiptPerforationDivider`, rincian per orang: subtotal, pajak, ongkir, total) + sorotan badge `#10B981` `"Total pas"` hanya muncul saat `result.isComplete && result.itemsSubtotal > 0`, serta opsi toggle `"Simpan porsiku ke pengeluaran"` (aktif default).
   * Sticky bottom bar (dengan `SafeArea`): menampilkan total porsi saya + tombol aksi utama (`Simpan Porsiku` saat `saveMyShare == true`, atau `Simpan Split Bill` saat `saveMyShare == false`; non-aktif jika `!result.isComplete` atau item kosong).
   * **Alur setelah simpan berhasil:** Layar tetap berada di `SplitBillScreen` sambil menampilkan banner konfirmasi (`"Porsi Rp XX.XXX tercatat ke pengeluaran"` atau `"Split bill tersimpan"`) beserta tombol `"Kembali ke Beranda"` (mengembalikan `ExpenseModel?` ke `HomeScreen`/`HomeBloc`), dan tombol simpan terkunci selama draft belum diubah lagi agar tidak terjadi pencatatan ganda.

## 10. Verification Plan (Tahap 1)

* Unit test murni untuk `split_calculator.dart` (semua invarian dan edge case) dan `rupiah_formatter.dart`.
* BLoC test untuk `HomeBloc` (load, empty, error, month switch, optimistic delete + rollback on failure) dan `SplitBillBloc` (tambah teman/item, ubah `myName`, hitung ulang otomatis, simpan porsi saya ke repository).
* Widget test untuk `LoginScreen`, `HomeScreen` (termasuk state empty/error + dismissible), `AddExpenseSheet` (keypad + pilih kategori + simpan), dan `SplitBillScreen`, diuji pada viewport sempit (`360x640`) dan dengan text scaling besar (`1.3x`) untuk memastikan nol `RenderFlex overflow`.
* Jalankan `flutter analyze` dan `flutter test` hingga seluruhnya lolos.
