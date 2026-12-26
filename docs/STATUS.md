# Status Proyek Bonkuin

Terakhir diperbarui pada `2026-12-26`, mencakup alur hubungkan HP sekali dan langsung masuk tanpa login/PIN harian, diagnosis APK sebelumnya, ekspor/backup, serta startup emulator Windows. Target saat ini adalah penggunaan pribadi. Alur akses terbaru dijelaskan dalam [panduan perangkat](./DEVICE_ACCESS.md), sedangkan signing dan penerapan ada pada [panduan rilis pribadi](./PERSONAL_RELEASE.md).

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
| Sesi pribadi, logout server, pembatas login, dan pembatasan demo | Selesai di repository | `51d44f5` | Migrasi dan pergantian password dilaporkan selesai oleh pengguna, deploy belum dikonfirmasi |
| Pemulihan draft dan retry pengeluaran manual | Selesai di repository | `8accd7a` | Ditinjau melalui kode dan diff, tanpa tes atau build |
| Signing rilis Android dan konfigurasi API HTTPS | Selesai di repository, kunci lokal sudah dibuat | `28f6230`, `51d44f5` | APK release `1.0.0+2` berhasil dibuild dan signature diverifikasi; backup kunci di luar workspace belum dikonfirmasi |

Alamat API bawaan mobile adalah `https://bonkuin.vercel.app`. Keterangan deploy MVP berasal dari catatan sesi sebelumnya. Kondisi layanan dan versi yang sedang live tidak diperiksa ulang pada pembaruan ini.

## Sudah Diimplementasikan

### Koneksi Perangkat Otomatis, 26 Desember 2026

- [x] Pengguna memilih data tetap di server, menghubungkan HP sekali, lalu masuk otomatis.
- [x] Produksi memakai kode aktivasi/pemulihan sekali, tanpa membuat PIN/password, tanpa lock latar belakang, serta tanpa tombol Kunci/Keluar di Beranda.
- [x] Koneksi tersimpan atomik per API melalui FlutterSecureStorage; Beranda dibuka dari profil lokal tanpa menunggu autentikasi server.
- [x] Endpoint setup dan refresh menggunakan tabel lama, token 365 hari, serta pembaruan token yang sama pada 30 hari terakhir melalui startup/foreground/request API yang berhasil.
- [x] Setup mendukung retry setelah respons hilang, rollback penolakan pasti, pencabutan sesi lama, dan perlindungan dari request/refresh yang terlambat. Login password lama tetap ditolak setelah record akses pribadi disiapkan.
- [x] Sambutan `Welcome!` dan pengingat mencatat pengeluaran berada langsung di Beranda.
- [x] ID akun/API, cache/draft, repository transaksi, format backup, dan vault PIN lama dipertahankan; tidak ada dependency atau migrasi database baru.
- [ ] Deploy backend dengan `/api/access/device/setup` dan `/api/access/device/refresh`.
- [ ] Build serta pasang APK pengganti dengan signing yang sama; APK `1.0.0+2` tetap memakai PIN.
- [ ] Periksa runtime hubungkan HP, pembukaan ulang, foreground, refresh, dan revokasi ketika diizinkan pengguna.

Kode/diff ditinjau termasuk peninjauan independen, dan Dart diformat. Tes, analyze, typecheck/lint, build, deploy, serta reset akses tambahan tidak dijalankan. Detail ada pada [panduan akses perangkat](./DEVICE_ACCESS.md).

### APK Release Pribadi, 25 Desember 2026

- [x] Build release universal `1.0.0+2` berhasil, memakai API produksi dan signing key pribadi.
- [x] Signature APK diverifikasi dan fingerprint sertifikat cocok dengan keystore release; metadata mengonfirmasi nama Bonkuin, package `com.kresna.bonkuin`, versi, dan mode tanpa debuggable.
- [x] Output serta salinan bernama siap, dengan checksum dan metadata lokal tersimpan.
- [x] Pengguna melaporkan APK sudah dipasang di HP pada `2026-12-26`.
- [ ] Akses pada HP berhasil dipulihkan; pengguna melaporkan kegagalan PIN dan pemulihan memakai file aktivasi lama.
- [ ] Build APK baru yang menyertakan perbaikan penanganan aktivasi di bawah.

Build ini diminta eksplisit oleh pengguna setelah implementasi fitur. Tes dan analyze tetap tidak dijalankan. File, ukuran, checksum, provenance sumber, serta panduan pergantian dari APK debug dicatat pada [catatan APK release](./ANDROID_RELEASE_1.0.0.md).

### Identitas Aplikasi dan Panduan Pertama

- [x] Ikon struk Bonkuin untuk launcher Android, asset catalog iOS, serta favicon/manifest web.
- [x] Android adaptive icon dan lapisan monochrome; semua nama tampilan memakai `Bonkuin`.
- [x] Sumber SVG dan script ekspor ulang, tanpa dependency mobile tambahan.
- [x] Panduan satu layar berisi Catat, Split Bill, serta riwayat/CSV, dengan tombol lanjut dan lewati.
- [x] Status panduan per akun/API disimpan lokal, dengan state Navigator tetap hidup di bawah panduan. Sumber terbaru menempatkannya setelah koneksi perangkat, sedangkan APK lama masih memakai gate PIN.
- [x] Resource ikon/nama serta kode panduan masuk dalam APK release `1.0.0+2` yang berhasil dibuild.
- [ ] Pemasangan dan pemeriksaan launcher/panduan pada perangkat tujuan.

Asset diekspor dan PNG utama ditinjau secara visual. Dart diformat dan diff ditinjau, tanpa tes, analyze, atau build aplikasi. Rincian ada dalam [panduan identitas dan pemakaian pertama](./BRANDING_AND_FIRST_USE.md).

### Arsip PIN dan Kode Pemulihan, APK 1.0.0+2

- [x] Alur produksi tanpa form email/password: buat PIN enam angka, konfirmasi, lalu PIN pada pembukaan berikutnya.
- [x] Vault per API, sesi dalam memori, dan counter/jeda PIN salah persisten.
- [x] Kunci seluruh route ketika aplikasi ditinggalkan, pertahankan form/navigation, dan tombol Kunci aplikasi pada Beranda.
- [x] Aktivasi memakai sesi lama atau kode pemulihan, mempertahankan ID akun dan transaksi. CLI menyiapkan kode aktivasi tanpa menanam kredensial ke APK.
- [x] Setup/pemulihan disimpan sebelum request, mendukung retry setelah jawaban hilang, dan mencabut sesi lama secara transaksional.
- [x] Endpoint PIN serta login password lama memakai lock akun yang sama. Respons `401` lama tidak menghapus sesi baru.
- [x] Kode pemulihan ditampilkan dan dikonfirmasi sebelum masuk Beranda; backup format 2 menyertakan metadata akses dan pembaca tetap menerima format 1.
- [x] Deploy backend terbaru termasuk alur PIN dilaporkan selesai oleh pengguna pada `2026-12-25`.
- [x] Perbaikan kode `2026-12-26`: penolakan pasti pada setup pertama membersihkan vault percobaan dan kembali ke form setup; kegagalan pemulihan mempertahankan vault sebelumnya. Hasil request yang belum pasti tetap dapat dilanjutkan.
- [x] Pesan kegagalan aktivasi dibedakan dari ketidakcocokan akses server saat membuka PIN lokal.
- [x] Diagnosis baca-saja memastikan file aktivasi lama sudah tidak cocok dengan hash pemulihan aktif di database yang dikonfigurasi di workspace; health API produksi merespons `200` dan endpoint PIN tersedia.
- [x] Reset operasional diizinkan pengguna dan dijalankan setelah backup format 2 pada `2026-12-26`: kode aktivasi baru cocok, PIN server dikosongkan, semua sesi dicabut, dan isi seluruh tabel akun/transaksi tetap sama dibandingkan backup.
- [ ] Aktivasi/pemulihan APK di HP berhasil dengan kode baru melalui `Lupa PIN / Ganti HP`.
- [ ] Verifikasi runtime setup/unlock/background/recovery serta pemulihan backup ketika pengguna mengizinkan pengujian kembali.

Perbaikan aktivasi ditinjau melalui kode/diff dan format Dart, tanpa tes, analyze, build baru, migrasi, atau deploy. Backup serta reset akses dijalankan atas izin pengguna dan hasilnya diperiksa melalui pembacaan database serta arsip terenkripsi; transaksi dipertahankan. APK yang sudah dibagikan belum memuat perbaikan ini. Panduan lengkap: [PIN dan pemulihan akses](./PIN_ACCESS.md).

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

ID retry split bill dipulihkan melalui draft pada perbaikan 3. Pengeluaran manual kini juga memulihkan identitas retry melalui persiapan rilis pribadi.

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

### Persiapan Rilis Pribadi, 23 Desember 2026

- [x] Token berbatas waktu, termasuk token lama yang sebelumnya tidak memiliki tanggal kedaluwarsa.
- [x] Logout server idempoten, penanganan gagal logout, dan pembersihan sesi pada `401` tanpa logout berulang.
- [x] Pembatasan login per email dan IP melalui counter database, beserta SQL penambahan tabel.
- [x] Tombol demo hanya pada debug, seed dengan password eksplisit, dan CLI rotasi password yang mencabut semua sesi akun terkait.
- [x] Layar pemuatan sesi pada `AuthInitial`.
- [x] Draft pengeluaran manual terenkripsi dengan key retry, tanggal tetap, dan konfirmasi penyimpanan lokal sebelum request dikirim.
- [x] Signing Android khusus rilis, validasi ketersediaan kunci, dan pembuatan kunci lokal yang diabaikan Git.
- [x] Validasi HTTPS untuk API pada build release, batas ukuran JSON, dan respons JSON `no-store`.

Perubahan ini hanya ditinjau melalui kode dan diff. Tes, analyze, build, migrasi, dan deploy tetap tidak dijalankan.

### Perbaikan Build Windows, 23 Desember 2026

- [x] Reproduksi kegagalan `flutter run` pada `:share_plus:compileDebugKotlin`, dengan error penutupan/registrasi cache incremental Kotlin.
- [x] Menetapkan `kotlin.incremental=false` setelah task Kotlin yang sama berhasil memakai pengaturan tersebut.
- [x] `flutter run -d emulator-5554 --debug` berhasil membuild APK, memasangnya, dan memulai aplikasi pada emulator Android 16/API 36. Aktivitas Bonkuin terkonfirmasi terbuka dan proses tetap aktif setelah debugger diagnostik dihentikan.

Pemeriksaan ini hanya mencakup build debug, pemasangan, dan startup aplikasi. Tes otomatis, alur login/simpan melalui backend terbaru, serta build release belum diverifikasi.

### Startup Emulator Setelah Perpindahan SDK, 25 Desember 2026

- [x] Mereproduksi exit code `1`: `Unknown AVD name` karena environment proses masih menunjuk folder AVD lama setelah perpindahan SDK, sementara environment Windows tersimpan sudah benar.
- [x] Launcher PowerShell membaca ulang environment tersimpan dan menyerahkan startup ke shell desktop Windows. Pemanggilan `Start-Process` langsung sebelumnya belum cukup karena proses ikut menerima shutdown saat sesi editor ditutup. AVD yang sedang berjalan tidak diluncurkan ulang.
- [x] Task VS Code `Android: Jalankan emulator` dan panduan penggunaan tersedia tanpa menyimpan path SDK mesin ke konfigurasi proyek.
- [x] Environment daemon Dart/Flutter diselaraskan melalui `.vscode/settings.json` lokal yang diabaikan Git. Daemon VS Code kini mengenali AVD `Pixel_8_API_36`.
- [x] AVD Android 16/API 36 selesai boot dan daemon VS Code mencatat `device.added` untuk `emulator-5554`. Pengguna mengonfirmasi perangkat sudah muncul di pemilih perangkat.

Periksa environment Windows tersimpan dan `dart.env` lokal setelah memindahkan SDK. Tutup lalu buka kembali pemilih perangkat untuk memperbarui daftar. Data AVD dipertahankan. Tidak menjalankan tes otomatis, analyze, atau build aplikasi pada perbaikan ini.

### Konfirmasi Hapus Transaksi

- [x] Geser transaksi membuka dialog berisi catatan/kategori, nominal, dan tanggal sebelum penghapusan dimulai.
- [x] `Batal`, tombol kembali, atau menutup dialog mengembalikan baris tanpa mengirim permintaan hapus.
- [x] Setelah `Hapus` dikonfirmasi, pengguna tetap mendapat waktu `5` detik untuk `Urungkan`.
- [x] Jika data transaksi berubah saat dialog terbuka, konfirmasi dibatalkan agar pengguna memeriksa data terbaru.
- [x] Retry hapus yang gagal juga melewati konfirmasi dan jeda Urungkan.

Perubahan konfirmasi ditinjau melalui kode dan diff, tanpa tes atau build baru.

### Ekspor CSV Bulanan

- [x] Tombol `Ekspor CSV` pada Beranda untuk bulan yang sedang dipilih, dengan jumlah transaksi dan total sebelum menyimpan.
- [x] Simpan melalui pemilih lokasi perangkat atau bagikan file melalui aplikasi lain.
- [x] UTF-8 BOM, escaping koma/kutip/baris baru, nominal Rupiah bulat, serta perlindungan catatan dari interpretasi sebagai rumus spreadsheet.
- [x] Data yang sedang tampil dapat diekspor saat offline. Panel memberi keterangan jika data merupakan snapshot terakhir atau masih diperbarui.

Ekspor tidak tersedia selama jendela Urungkan masih aktif. Rincian format ada dalam [panduan ekspor dan backup](./EXPORT_AND_BACKUP.md). Kode dan diff ditinjau tanpa tes atau build baru.

### Backup Data Server

- [x] CLI `db:backup` membuat snapshot konsisten akun, pengeluaran, split bill, item, dan request idempotensi.
- [x] Arsip terenkripsi AES-256-GCM dengan kunci lokal terpisah, serta pencegahan menimpa file dan pengecualian arsip/kunci dari Git.
- [x] CLI `db:backup-info` membaca informasi arsip tanpa mencetak isi pribadi atau menghubungi database.
- [x] CLI `db:restore-backup` disediakan untuk target terpisah dengan seluruh tabel kosong, insert transaksional, dan pemulihan sequence ID.
- [x] Backup pertama dibuat dan dibuka kembali: 1 akun, 5 pengeluaran, 1 split bill, dan 2 item.
- [ ] Verifikasi pemulihan ke database kosong terpisah. Pemulihan belum dijalankan.
- [ ] Salin arsip dan kunci ke penyimpanan aman di luar komputer, pada tempat yang terpisah.

Pemakaian, cakupan, batas ukuran, dan prosedur pemulihan tersedia di [panduan ekspor dan backup](./EXPORT_AND_BACKUP.md). Tidak menjalankan tes otomatis atau build pada perubahan ini.

## Penerapan yang Dilaporkan Selesai

- [x] Migrasi database dilaporkan selesai oleh pengguna setelah perbaikan build Windows.
- [x] Pergantian password baru dilaporkan selesai oleh pengguna pada sesi yang sama.
- [x] Pengguna melaporkan akses sudah aman dan backend terbaru telah dideploy setelah implementasi PIN pada `2026-12-25`. Detail commit live dan runtime tidak diperiksa ulang oleh agent.

Status ini berdasarkan laporan pengguna. Database, kredensial, dan pencabutan token lama tidak diperiksa ulang pada pembaruan ini.

## Belum Diterapkan atau Belum Dikonfirmasi

Bagian ini berisi pekerjaan penerapan, terpisah dari implementasi yang sudah selesai.

- [ ] Konfirmasi detail versi backend yang sudah dilaporkan dideploy terhadap commit tujuan; agent belum melakukan pemeriksaan live ulang.
- [x] Buat APK release pribadi `1.0.0+2` yang mencakup seluruh perbaikan, beserta verifikasi signature dan metadata.
- [ ] Backup kunci signing ke tempat aman di luar workspace dan pasang APK release pada perangkat tujuan. APK debug sebelumnya sudah berhasil dijalankan pada emulator.
- [ ] Konfirmasi penggunaan fitur terbaru pada lingkungan tujuan setelah penerapan.
- [ ] Verifikasi perubahan terakhir cache/draft, fitur perbaikan 4, dan persiapan rilis pribadi ketika pengguna mengizinkan pengujian kembali.

Urutan penerapan adalah skema database, backend, lalu build mobile. Perbaikan 4 memakai tabel split bill yang sudah ada dan tidak menambah migrasi tersendiri. Tidak ada push, migrasi, deploy, atau distribusi build yang dilakukan dalam rangkaian perbaikan 1 sampai 4 ini.

## Belum Dikerjakan

### Pengalaman Pengguna dan Operasional

- [ ] Tambahkan pemilih bulan/tahun langsung dan pintasan ke bulan berjalan. Saat ini Beranda menyediakan tombol bulan sebelumnya/berikutnya.
- [ ] Tinjau transisi total saat header dipasang ulang atau berpindah bulan. [Header total](../mobile/lib/features/home/widgets/monthly_summary_header.dart) masih membuat `IntTween(begin: 0, end: monthTotal)`.
- [ ] Siapkan dan dokumentasikan logging serta alert error Vercel. Konfigurasi layanan live belum dikonfirmasi ulang.

Pendaftaran akun publik, pemulihan akun mandiri, dan persiapan listing toko aplikasi belum masuk target penggunaan pribadi ini.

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
| Persiapan rilis pribadi | Peninjauan kode dan diff, kunci signing lokal dibuat | Tidak menjalankan tes, analyze, build, migrasi, atau deploy |
| Perbaikan build Windows | Build debug, pemasangan, startup Flutter, dan proses/aktivitas Android terkonfirmasi | Emulator Android 16/API 36, tanpa tes otomatis atau build release |
| CSV dan backup | Peninjauan kode/diff CSV; backup nyata dibuat dan arsip berhasil dibuka | Pemilih simpan/bagikan CSV dan pemulihan database belum diverifikasi lewat runtime; tanpa tes otomatis atau build baru |
| Startup emulator setelah perpindahan SDK | Error path AVD lama direproduksi; worker desktop menjalankan emulator, boot selesai, daemon VS Code mencatat perangkat, dan pengguna mengonfirmasi perangkat muncul | Tanpa tes otomatis, analyze, atau build aplikasi |
| PIN dan pemulihan akses | Peninjauan kode/diff dan format Dart; dependency cryptography ditambahkan | Tanpa tes, analyze, build, migrasi, reset akses, atau deploy; alur runtime belum diverifikasi |
| Identitas dan panduan pertama | Ekspor ikon dan peninjauan visual PNG utama, kode/diff, serta format Dart | Tanpa tes, analyze, build/pemasangan aplikasi atau pemeriksaan runtime panduan |
| APK release pribadi | Build `1.0.0+2`, signature cocok dengan keystore pribadi, metadata dan checksum terkonfirmasi | Atas arahan pengguna; tanpa tes/analyze, pemasangan, atau pemeriksaan runtime |
| Diagnosis akses HP, 26 Desember 2026 | Backup format 2 berhasil dibuat/dibuka; reset akses diizinkan pengguna, kode baru cocok dan seluruh sesi dicabut; data akun/transaksi sama dengan backup | Perbaikan aktivasi ditinjau melalui kode/diff serta format Dart; tanpa tes, analyze, build baru, deploy, atau konfirmasi akses HP berhasil |
| Koneksi perangkat otomatis | Kode/diff termasuk peninjauan independen, format Dart, dan pemeriksaan whitespace | Tanpa tes/analyze/typecheck/lint/build/deploy/reset tambahan; alur HP dan kecepatan aktual belum diperiksa |
