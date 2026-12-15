# Status Proyek Bonkuin

Terakhir diperbarui pada `2026-12-15`, berdasarkan kode dan commit sampai `da741d9`.

Dokumen ini menjadi acuan status implementasi. [PRD](../prd.md) menjelaskan kebutuhan dan kontrak API, sedangkan [specs](./superpowers/specs/) dan [plans](./superpowers/plans/) menyimpan desain serta rencana tahap awal.

`[x]` berarti implementasi sudah tersedia di repository. Status pengujian dan penerapan ke produksi dicatat terpisah. Pembaruan dokumentasi ini tidak menjalankan tes, analyze, build, migrasi, atau deploy.

## Ringkasan

| Bagian | Status kode | Commit | Status penerapan / verifikasi |
| --- | --- | --- | --- |
| UI mobile, kalkulator split bill, dan laporan bulanan | Selesai | `38ac789` | Verifikasi tahap awal sudah tercatat |
| Backend, autentikasi, database, dan API MVP | Selesai | `8448d6c`, `bc55563` | Deploy MVP ke Vercel sudah tercatat |
| Integrasi mobile dengan API | Selesai | `5dff684` | Build debug dan pemeriksaan emulator sudah tercatat |
| Pencegahan simpan ganda saat retry | Selesai | `c3fe637` | Verifikasi lokal sudah tercatat, penerapan skema dan backend belum dikonfirmasi |
| Pilih tanggal, edit pengeluaran, dan urungkan hapus | Selesai | `a9dec2c` | Verifikasi lokal sudah tercatat, deploy backend dan build mobile baru belum dikonfirmasi |
| Cache bulanan dan pemulihan draft | Selesai | `816fe96` | Perubahan terakhir belum diuji ulang, build mobile baru belum dikonfirmasi |
| Riwayat, berbagi ringkasan, dan kategori split bill | Selesai | `da741d9` | Ditinjau melalui kode dan diff, belum dites atau dibuild, deploy belum dikonfirmasi |

Alamat API bawaan mobile adalah `https://bonkuin.vercel.app`. Keterangan deploy MVP berasal dari catatan sesi sebelumnya. Kondisi layanan dan versi yang sedang live tidak diperiksa ulang pada pembaruan ini.

## Sudah Diimplementasikan

### Fondasi dan Fitur MVP

- [x] Monorepo Flutter mobile dan Next.js App Router API, dengan Drizzle ORM dan Neon PostgreSQL.
- [x] Tema dan komponen Style 1B, angka Rupiah tabular, transisi layar, serta dukungan reduced motion.
- [x] Login Bearer token, hash password scrypt, penyimpanan sesi melalui `FlutterSecureStorage`, logout lokal, dan penanganan respons `401`.
- [x] Beranda dengan total bulanan, navigasi bulan sebelumnya/berikutnya, daftar transaksi per tanggal, serta state loading, kosong, dan gagal.
- [x] Form pengeluaran dengan keypad angka, kategori `Makan`, `Ngopi`, `Transport`, `Lainnya`, dan catatan opsional.
- [x] Laporan bulanan per kategori, persentase, urutan nominal, dan penanganan kategori dengan nominal tertinggi yang sama.
- [x] Kalkulator split bill per item dan peserta, pajak serta ongkir proporsional, dan penyesuaian pembulatan agar jumlah porsi sama dengan total tagihan.
- [x] Simpan tagihan dan item, dengan opsi mencatat porsi pribadi sebagai pengeluaran dalam satu transaksi database.
- [x] Klien API dengan timeout, warm-up layanan, retry melalui antarmuka, dan pemisahan repository remote serta fake.

### Perbaikan 1, Pencegahan Simpan Ganda

Commit `c3fe637`.

- [x] Pengeluaran dan split bill memakai `Idempotency-Key` yang tetap sama saat isi permintaan yang dicoba ulang belum berubah.
- [x] Tanggal percobaan pertama dipertahankan saat retry, termasuk ketika melewati tengah malam.
- [x] Tabel `idempotency_requests` menyimpan identitas permintaan, hash payload, dan respons dalam transaksi SQL yang sama dengan data utama.
- [x] Payload berbeda dengan key yang sudah dipakai menerima `409 IDEMPOTENCY_CONFLICT`.
- [x] Respons simpan hanya menandai draft yang dikirim. Input yang berubah selama request tetap dapat disimpan berikutnya.

ID retry pengeluaran manual mengikuti masa hidup form. ID retry split bill kini ikut dipulihkan melalui draft pada perbaikan 3.

### Perbaikan 2, Tanggal, Edit, dan Urungkan Hapus

Commit `a9dec2c`.

- [x] Pemilih tanggal berbahasa Indonesia pada form pengeluaran.
- [x] Ketuk transaksi untuk mengedit nominal, kategori, catatan, atau tanggal dengan data lama sudah terisi.
- [x] `PATCH /api/expenses/[id]` menerima perubahan parsial, memeriksa kepemilikan, serta mempertahankan ID, source, dan waktu pembuatan.
- [x] Geser hapus memberi waktu `5` detik untuk `Urungkan` sebelum request dikirim.
- [x] Refresh dan perpindahan bulan mempertahankan status penghapusan tertunda. Kegagalan mengembalikan transaksi, sedangkan logout atau aplikasi masuk latar belakang menyelesaikan penghapusan tertunda.

### Perbaikan 3, Cache Bulanan dan Pemulihan Draft

Commit `816fe96`.

- [x] Cache bulanan terenkripsi, dipisahkan menurut akun dan URL API.
- [x] Refresh gagal mempertahankan daftar, total, serta laporan terakhir dan menampilkan waktu pembaruan beserta retry.
- [x] Simpan, edit antarbulan, dan hapus memperbarui cache. Respons refresh yang datang terlambat diperiksa terhadap perubahan transaksi.
- [x] Draft split bill memulihkan judul, peserta, item, pajak, ongkir, pilihan porsi pribadi, ID retry, dan tanggal percobaan pertama.
- [x] Penulisan lokal diurutkan antar instance. Pembersihan setelah simpan mempertahankan draft yang lebih baru.
- [x] Gangguan penyimpanan draft ditampilkan dan tetap memungkinkan pengguna menyimpan ke server.

### Perbaikan 4, Riwayat, Berbagi, dan Kategori Split Bill

Commit `da741d9`.

- [x] `GET /api/split-bills` menyediakan daftar milik pengguna dengan pagination berdasarkan ID.
- [x] `GET /api/split-bills/[id]` menyediakan item dan rincian per orang, dengan total tersimpan sebagai acuan perhitungan tagihan lama.
- [x] Tautan riwayat pada Beranda, layar daftar dan rincian, tarik untuk refresh, muat halaman berikutnya, serta retry.
- [x] Tombol Salin ringkasan dan Bagikan melalui `share_plus` pada pembagian lengkap dan rincian tagihan tersimpan.
- [x] Pemilih kategori porsi pribadi dengan nilai awal `Makan`. Pilihan ikut tersimpan dalam draft dan tetap mendukung retry dari draft lama.

Riwayat belum menyimpan hubungan tagihan dengan pengeluaran atau penanda porsi pribadi. Karena itu, layar rincian menampilkan semua peserta tanpa menandai `Porsiku` atau status pencatatan pengeluaran.

## Belum Diterapkan atau Belum Dikonfirmasi

Bagian ini berisi pekerjaan penerapan, terpisah dari implementasi yang sudah selesai.

- [ ] Konfirmasi penerapan [SQL tabel idempotensi](../backend/sql/001_idempotency_requests.sql) pada database tujuan. Skema repository kini memiliki enam tabel, sedangkan catatan deploy MVP hanya mencakup lima tabel awal.
- [ ] Deploy backend yang mencakup idempotensi, edit pengeluaran, riwayat split bill, dan kategori porsi pribadi.
- [ ] Buat dan distribusikan build mobile yang mencakup perbaikan 1 sampai 4.
- [ ] Konfirmasi penggunaan fitur terbaru pada lingkungan tujuan setelah penerapan.
- [ ] Verifikasi perubahan terakhir cache/draft dan fitur perbaikan 4 ketika pengguna mengizinkan pengujian kembali.

Urutan penerapan adalah skema database, backend, lalu build mobile. Perbaikan 4 memakai tabel split bill yang sudah ada dan tidak menambah migrasi tersendiri. Tidak ada push, migrasi, deploy, atau distribusi build yang dilakukan dalam rangkaian perbaikan 1 sampai 4 ini.

## Belum Dikerjakan

### Sesi dan Rilis

- [ ] Batasi tombol `Isi akun demo` pada build pengembangan. [Form login](../mobile/lib/features/auth/widgets/login_form.dart) masih menampilkannya tanpa pemeriksaan mode build.
- [ ] Rotasi kredensial seed sebelum pemakaian produksi. Nilai default masih ada dalam seed dan fake repository, sedangkan status rotasi akun live belum dikonfirmasi.
- [ ] Tambahkan revokasi token melalui endpoint logout. [Logout remote](../mobile/lib/data/repositories/remote/remote_auth_repository.dart) saat ini hanya membersihkan penyimpanan perangkat.
- [ ] Terapkan masa berlaku token saat login. [Penerbitan token](../backend/src/lib/login-handler.ts) masih memakai `expiresAt: null`, walaupun pemeriksaan tanggal kedaluwarsa sudah tersedia pada autentikasi backend.
- [ ] Batasi percobaan login gagal. Rate limit belum tersedia pada handler login.
- [ ] Konfigurasikan signing Android untuk rilis. [Konfigurasi release](../mobile/android/app/build.gradle.kts) masih menggunakan debug signing.

### Pengalaman Pengguna dan Operasional

- [ ] Tampilkan layar pemuatan sesi pada `AuthInitial` agar login tidak sempat muncul saat sesi lokal sedang dibaca.
- [ ] Tambahkan pemilih bulan/tahun langsung dan pintasan ke bulan berjalan. Saat ini Beranda menyediakan tombol bulan sebelumnya/berikutnya.
- [ ] Tinjau transisi total saat header dipasang ulang atau berpindah bulan. [Header total](../mobile/lib/features/home/widgets/monthly_summary_header.dart) masih membuat `IntTween(begin: 0, end: monthTotal)`.
- [ ] Siapkan dan dokumentasikan logging serta alert error Vercel. Konfigurasi layanan live belum dikonfirmasi ulang.

Pembaruan README mobile sudah selesai dalam pembaruan dokumentasi ini.

## Catatan Verifikasi Sebelumnya

Angka berikut berasal dari catatan sesi sebelumnya. Hasilnya berlaku pada tahap yang disebutkan dan tidak menyatakan bahwa commit terbaru telah lulus pemeriksaan tersebut.

| Tahap | Hasil yang tercatat | Batas cakupan |
| --- | --- | --- |
| Backend MVP | 49 tes, typecheck, lint, build, dan pemeriksaan API live | Sebelum perbaikan 1 sampai 4 |
| Integrasi mobile MVP | 87 tes, analyze, build APK debug, dan pemeriksaan emulator | Sebelum perbaikan 1 sampai 4 |
| Perbaikan 1 | 56 tes backend, 90 tes Flutter, typecheck, lint, analyze, dan build backend | Commit `c3fe637` |
| Perbaikan 2 | 62 tes backend, 100 tes Flutter, typecheck, lint, analyze, dan build backend | Commit `a9dec2c` |
| Perbaikan 3 | Rangkaian 114 tes Flutter sempat lulus sebelum revisi terakhir pengurutan penulisan | Revisi terakhir pada commit `816fe96` belum diuji ulang setelah pengguna menghentikan tes |
| Perbaikan 4 | Peninjauan kode dan diff | Tidak menjalankan tes, analyze, atau build sesuai arahan pengguna |
