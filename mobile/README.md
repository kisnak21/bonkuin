# Bonkuin Mobile

Aplikasi Flutter untuk mencatat pengeluaran harian, melihat laporan bulanan, dan membagi tagihan per peserta. State dikelola dengan `flutter_bloc`, nominal memakai Rupiah bulat, dan komponen antarmuka menggunakan tema Style 1B.

## Status Implementasi

Status sumber per `2026-12-26`, mencakup koneksi perangkat otomatis tanpa PIN/login harian.

- [x] Nama tampilan Bonkuin serta ikon struk sendiri pada Android, iOS, dan web, termasuk adaptive/themed icon Android.
- [x] Panduan pertama satu layar dengan tiga tips, bisa dilewati dan tersimpan per akun/API.
- [x] Hubungkan HP sekali dengan kode aktivasi/pemulihan; berikutnya langsung Beranda tanpa PIN atau request login harian.
- [x] Kode pemulihan pengganti untuk menghubungkan ulang/ganti HP, dengan konfirmasi penyimpanan kode baru.
- [x] Kembali dari latar belakang tetap terbuka; Beranda produksi tidak menampilkan tombol Kunci/Keluar.
- [x] Koneksi lokal melalui FlutterSecureStorage, refresh sesi di latar belakang, serta perlindungan sesi baru dari respons `401` lama.
- [x] Sambutan `Welcome!` dan pengingat mencatat pengeluaran langsung di Beranda.
- [x] Beranda dengan navigasi bulan, transaksi per tanggal, dan laporan kategori bulanan.
- [x] Tambah dan edit pengeluaran, kategori, catatan, dan pemilih tanggal.
- [x] Konfirmasi sebelum geser hapus, berisi rincian transaksi. Setelah memilih `Hapus`, tersedia waktu `5` detik untuk `Urungkan`. Retry penghapusan juga memakai alur yang sama.
- [x] Ekspor CSV bulan terpilih, simpan melalui pemilih file perangkat, atau bagikan. Panel menampilkan jumlah, total, dan keterangan data terakhir ketika offline.
- [x] Draft pengeluaran baru dan pemulihan identitas request yang belum terkonfirmasi.
- [x] Cache bulanan terenkripsi per akun dan URL API, dengan data terakhir tetap tampil saat refresh gagal.
- [x] Split bill per item, peserta, pajak, ongkir, dan opsi menyimpan porsi pribadi.
- [x] Pemulihan draft split bill beserta key retry, tanggal percobaan pertama, dan kategori porsi pribadi.
- [x] Riwayat serta rincian tagihan tersimpan, pagination, refresh, dan retry.
- [x] Salin dan bagikan ringkasan per orang melalui menu berbagi perangkat dengan `share_plus`.
- [x] Konfigurasi signing rilis khusus, kunci lokal yang diabaikan Git, dan API HTTPS pada release.

APK release universal `1.0.0+2` berhasil dibuat pada `2026-12-25`, memakai API produksi dan signing pribadi. Pengguna memasangnya di HP dan melaporkan masalah akses. Perubahan koneksi otomatis belum masuk artifact tersebut. Build baru dan deploy endpoint perangkat belum dijalankan. Tes otomatis/analyze tidak dijalankan. Detail ada pada [catatan APK release](../docs/ANDROID_RELEASE_1.0.0.md).

Deploy backend dengan `/api/access/device/setup` dan `/api/access/device/refresh` sebelum memakai APK baru. Skema tetap memakai tabel akses yang sudah ada, tanpa migrasi atau dependency tambahan. Perangkat dengan sesi login lama yang masih valid dapat terhubung otomatis; pembaruan dari versi PIN memerlukan kode terbaru sekali. Langkah lengkap ada dalam [panduan akses perangkat](../docs/DEVICE_ACCESS.md).

Panduan awal muncul sekali setelah koneksi HP dan penyimpanan kode pemulihan selesai. Pilih `Buka Beranda` atau `Lewati panduan` untuk melanjutkan. Ikon dan nama launcher mengikuti paket aplikasi, sehingga perlu menghentikan run lama lalu menjalankan `flutter run` kembali. Sumber ikon dan cara ekspor ulang ada pada [panduan identitas aplikasi](../docs/BRANDING_AND_FIRST_USE.md). Ikon dan panduan sudah masuk APK release sebelumnya; pemasangan serta runtime panduan belum diperiksa oleh agent.

## Menjalankan Aplikasi

Gunakan Flutter yang mendukung versi Dart dalam [pubspec.yaml](./pubspec.yaml), yaitu `^3.14.3`.

```powershell
Set-Location mobile
flutter pub get
flutter run
```

Jika terminal sudah berada di `mobile/`, jalankan langsung dua perintah terakhir.

Jika beberapa perangkat terdeteksi, pilih ID emulator dari `flutter devices`:

```powershell
flutter run -d emulator-5554 --debug
```

Pada Windows, task `:share_plus:compileDebugKotlin` sempat gagal dengan `Could not close incremental caches` dan `Storage ... is already registered`. Task berhasil setelah kompilasi incremental Kotlin dimatikan. [gradle.properties](./android/gradle.properties) kini menetapkan `kotlin.incremental=false`. Pengaturan ini dapat menambah waktu kompilasi Kotlin, sementara hot reload Dart tetap tersedia.

### Emulator Windows Setelah Memindahkan SDK

Editor atau terminal yang masih terbuka dapat membawa environment lama walaupun environment Windows sudah diperbarui. Pada `2026-12-25`, emulator gagal dengan `Unknown AVD name` karena SDK/AVD telah berpindah ke `D:\Dev`, sementara `ANDROID_AVD_HOME` dan `ANDROID_USER_HOME` proses masih menunjuk `F:\Dev`.

Dari root repository, gunakan launcher yang membaca ulang environment Windows tersimpan:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\start-android-emulator.ps1
```

Pada workspace root di VS Code, buka `Tasks: Run Task` lalu pilih `Android: Jalankan emulator`. Launcher menyerahkan startup ke shell desktop Windows agar proses emulator berada di luar sesi editor. `Start-Process` langsung dari terminal saja belum memisahkannya dari job proses editor. Cara peluncuran desktop mengikuti [shell automation Windows](https://devblogs.microsoft.com/oldnewthing/20200122-00/?p=103355). Kebijakan eksekusi pada perintah di atas hanya berlaku untuk proses launcher, tanpa mengubah kebijakan Windows tersimpan.

AVD awal adalah `Pixel_8_API_36`. AVD yang sudah berjalan tidak diluncurkan lagi. Gunakan `-AvdName NAMA_AVD` untuk perangkat lain, atau `-ColdBoot` jika ingin memulai tanpa memuat snapshot. Keduanya mempertahankan data perangkat. Log startup, worker desktop, dan error tersimpan di `.backups/emulator-diagnostics/` serta diabaikan Git.

Environment Windows tersimpan harus menunjuk ke folder yang benar. Daemon Dart/Flutter milik VS Code juga dapat membawa environment lama meskipun CLI launcher sudah benar. Pada mesin ini, `dart.env` di `.vscode/settings.json` lokal sudah diselaraskan dengan environment Windows, dan log daemon diaktifkan untuk memeriksa event `device.added`. Settings tersebut diabaikan Git karena berisi path SDK mesin. Sesuaikan lagi bila SDK dipindahkan.

Tutup lalu buka kembali pemilih perangkat setelah emulator selesai boot. Pilih `sdk gphone64 x86 64` atau ID Android yang terdeteksi sebelum menekan F5. Pada `2026-12-25`, daemon VS Code mencatat `device.added` untuk `emulator-5554`, dan pengguna mengonfirmasi perangkat sudah muncul di pemilih perangkat.

### Alamat API

Alamat API bawaan adalah `https://bonkuin.vercel.app`, diatur oleh [ApiConfig](./lib/data/network/api_config.dart). Memilih API lain dilakukan saat menjalankan atau membuat build:

```powershell
flutter run --dart-define=BONKUIN_API_URL=https://alamat-api-tujuan
```

Pastikan API tujuan memiliki skema dan endpoint perangkat yang sesuai. HP dihubungkan ke akun server yang sudah ada melalui sesi lama atau kode aktivasi/pemulihan sekali.

## Penyimpanan dan Batasan

Format CSV, cakupan snapshot, dan batas ukuran file dijelaskan dalam [panduan ekspor dan backup](../docs/EXPORT_AND_BACKUP.md). Ekspor tidak tersedia saat daftar kosong atau masih ada penghapusan yang dapat diurungkan.

Ekspor CSV menambah plugin native `file_picker`. Setelah memperbarui dependency, hentikan aplikasi lalu jalankan ulang dengan `flutter run`; hot reload saja tidak mendaftarkan plugin native baru.

Backup data server dijalankan melalui CLI backend. Draft dan cache lokal perangkat tidak ikut dicadangkan. Simpan draft penting ke server sebelum berganti perangkat atau instalasi aplikasi.

Koneksi perangkat dan data lokal menggunakan `FlutterSecureStorage`; Bearer request produksi berada dalam memori saat aplikasi dipakai. Koneksi berlaku 365 hari dan diperpanjang di latar belakang saat memasuki 30 hari terakhir. Cache bulanan dan draft dipisahkan berdasarkan akun serta URL API. Cache mempertahankan data yang sudah dimuat saat koneksi gagal. Penyimpanan pengeluaran dan tagihan tetap membutuhkan respons server, dengan identitas retry untuk mencegah pencatatan ganda. Vault PIN versi lama dipertahankan tanpa dibuka atau dihapus otomatis.

Riwayat mengambil tagihan dari server dan belum menyimpan relasi ke pengeluaran atau penanda porsi pribadi. Ringkasan tagihan lama menampilkan semua peserta tanpa label `Porsiku`.

## Belum Selesai

- [ ] Pemilih bulan/tahun langsung dan pintasan kembali ke bulan berjalan.
- [ ] Peninjauan transisi angka total saat header dipasang ulang atau berpindah bulan.
- [ ] Build baru dan konfirmasi penerapan fitur terbaru. Verifikasi yang tertunda menunggu arahan pengguna.

Backend mengimplementasikan revokasi token, masa berlaku, serta pembatas akses. Pengguna melaporkan migrasi, pergantian password, dan deploy versi PIN selesai. Endpoint koneksi perangkat belum dideploy. Backup kunci lokal serta langkah penerapan dijelaskan dalam [panduan rilis pribadi](../docs/PERSONAL_RELEASE.md).
