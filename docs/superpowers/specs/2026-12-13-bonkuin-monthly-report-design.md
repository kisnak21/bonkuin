# Bonkuin Monthly Report Feature Design Specification

> **Status:** Implementasi laporan bulanan selesai pada `38ac789`.
> **Cakupan dokumen:** Arsip desain awal. Penanganan cache dan refresh pada Beranda telah diperbarui dalam `816fe96`. Status terbaru dan verifikasi yang tertunda dicatat dalam [STATUS.md](../../STATUS.md), diperbarui `2026-12-15`.
> **Target:** Tahap 1 (`mobile/` : inline Monthly Report Card di `HomeScreen` + kalkulator agregasi di `utils/`)
> **Pendekatan dipilih:** Opsi A (Kartu Report Ringkas langsung di Beranda)

## 1. Intent & Why

Pengguna ingin setiap membuka Bonkuin atau mengganti bulan di Beranda (`HomeScreen`), laporan pengeluaran bulan tersebut **langsung terbaca tanpa tap tambahan**: total keluar bulan itu sudah terlihat di header, dan di bawah aksi cepat langsung terlihat kategori mana yang paling menguras pengeluaran (`Makan`, `Ngopi`, `Transport`, atau `Lainnya`) beserta urutan rinciannya.

Cakupan dikunci ke **uang keluar saja** (sesuai `prd.md` dan alur input `< 5` detik tanpa mengganggu kontrak API Tahap 2 `GET /api/expenses?month=YYYY-MM`).

## 2. Approaches Considered & Selected

1. **Opsi A (Dipilih): Kartu Report Ringkas langsung di `HomeScreen`**
   - Menampilkan kartu sketchbook di bawah `QuickActionRow` berisi sorotan kategori pengeluaran terbesar bulan aktif serta daftar 4 kategori (`Makan`, `Ngopi`, `Transport`, `Lainnya`) terurut dari nominal terbesar ke terkecil.
   - *Kelebihan:* 0 tap, langsung terlihat saat buka app dan otomatis ikut terbarui saat ganti bulan, tambah catatan, `Split Bill`, maupun swipe hapus; tidak menambah route baru maupun perubahan API Tahap 2.
   - *Trade-off:* Daftar transaksi harian bergeser ~180–210 dp ke bawah dan detail sekunder (seperti rata-rata harian) ditahan agar Beranda tetap lega di `360x640`.
2. **Opsi B: Strip 1 baris di Beranda + Layar `MonthlyReportScreen`**
   - Beranda tetap sangat ringkas, tetapi pengguna harus tap 1 kali untuk melihat rincian keempat kategori dan menambah 1 layar navigasi baru.
3. **Opsi C: Tab `Catatan | Report` di Beranda**
   - Rincian kategori tidak langsung tampak saat aplikasi pertama kali dibuka sebelum pengguna menekan tab `Report`.

## 3. Scope, Non-Goals, & Constraints

* **In scope:** Agregasi pengeluaran per bulan aktif (`totalAmount`, `transactionCount`, `topCategories`, rincian 4 `ExpenseCategory`), widget `MonthlyReportCard` bergaya 1B di `HomeScreen`, unit test agregator, serta widget/layout test termasuk `360x640` + `TextScaler.linear(1.3)` + `disableAnimations: true`.
* **Non-goals:** Pencatatan pemasukan (`masuk`), grafik lintas beberapa bulan, filter interaktif tap-to-filter transaksi, maupun endpoint backend baru.
* **Constraints:**
  * Nominal tetap bertipe `int` Rupiah dengan `FontFeature.tabularFigures()`.
  * Semua warna, radius, spacing, dan durasi berasal dari `mobile/lib/theme/app_tokens.dart` (0 hardcoded hex, 0 em dash).
  * Setiap komponen progress bar non-teks memenuhi kontras WCAG AA (`>= 3.0:1`), misalnya `AppColors.accentPressed` (`#0284C7`) di atas `AppColors.surfaceMuted` (`#F1F5F9`) = `>= 3.7:1`, dan `AppColors.inkMuted` (`#64748B`) untuk peringkat di bawahnya.
  * Target ukuran file widget `<= ~150` baris.

## 4. Architecture & Calculation Rules

### Data Aggregator (`mobile/lib/utils/monthly_report.dart`)
* Fungsi murni `calculateMonthlyReport(List<ExpenseModel> expenses)` mengembalikan `MonthlyReportSummary`:
  * `totalAmount (int)`: jumlah seluruh `expense.amount` di bulan aktif.
  * `transactionCount (int)`: jumlah item transaksi di bulan aktif.
  * `categories (List<MonthlyCategoryShare>)`: selalu memuat keempat `ExpenseCategory` (`Makan`, `Ngopi`, `Transport`, `Lainnya`), diurutkan `amount` terbesar ke terkecil, lalu seri dipecah deterministik berdasarkan urutan enum `ExpenseCategory.values`.
  * `topCategories (List<MonthlyCategoryShare>)`: seluruh kategori dengan `amount == maxAmount` ketika `totalAmount > 0` (mendukung status seri bila ada 2+ kategori dengan nominal tertinggi sama).
  * `percent (int)` per kategori: jika `totalAmount == 0`, semua `0`; jika `totalAmount > 0`, dihitung memakai alokasi largest-remainder agar jumlah persentase kategori bernilai `> 0` tepat `100%` (menjamin kategori bernilai `> 0` tidak pernah terpotong salah atau melampaui 100%).
  * `fraction (double)` untuk bar proporsional: `totalAmount == 0 ? 0.0 : amount / totalAmount`.

### UI Card (`mobile/lib/features/home/widgets/monthly_report_card.dart`)
* Ditampilkan di `HomeScreen` tepat di bawah `QuickActionRow` hanya saat `state.status == HomeStatus.loaded && state.expenses.isNotEmpty`. (Saat `empty`, `loading`, atau `error`, `HomeEmptyCard` / `HomeLoadingCard` / `HomeErrorCard` tetap tampil tanpa kartu report kosong.)
* Struktur kartu:
  1. Header kartu: sub-label `report keluar` (`sketchNote`) di kiri dan badge `N transaksi` di kanan.
  2. Sorotan utama (`AppColors.accentSoft` + border `AppColors.ink`): `"Paling banyak di Ngopi · Rp 75.000 (48%)"` (atau `"Paling banyak (seri): Makan, Ngopi · Rp 25.000"` bila tertinggi sama).
  3. `ReceiptPerforationDivider` pemisah bon.
  4. Daftar 4 kategori terurut: nama kategori + jumlah transaksi (`2x`) di kiri, `Rp 75.000 · 48%` (`tabularFigures`) di kanan, dan progress bar tipis (`height: 8`) yang menganimasikan lebar secara implisit (`AppDurations.normal` / instan saat `disableAnimations == true`).
