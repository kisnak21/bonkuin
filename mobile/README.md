# Bonkuin Mobile

Aplikasi Flutter untuk mencatat pengeluaran harian, melihat laporan bulanan, dan membagi tagihan per peserta. State dikelola dengan `flutter_bloc`, nominal memakai Rupiah bulat, dan komponen antarmuka menggunakan tema Style 1B.

## Status Implementasi

Status per `2026-12-23`, mencakup persiapan APK pribadi.

- [x] Login dan penyimpanan sesi aman, logout server, serta penanganan respons `401`.
- [x] Layar pemuatan sesi dan tombol demo hanya pada debug.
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

Implementasi terbaru memerlukan backend yang telah diperbarui dan APK release baru. Pada `2026-12-23`, build debug, pemasangan, dan startup melalui `flutter run` berhasil pada emulator Android 16. Tes otomatis, pemeriksaan alur fitur terbaru, serta build release belum dijalankan. Riwayat verifikasi tercatat dalam [status proyek](../docs/STATUS.md).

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

Alamat API bawaan adalah `https://bonkuin.vercel.app`, diatur oleh [ApiConfig](./lib/data/network/api_config.dart). Memilih API lain dilakukan saat menjalankan atau membuat build:

```powershell
flutter run --dart-define=BONKUIN_API_URL=https://alamat-api-tujuan
```

Pastikan API tujuan memiliki skema dan endpoint yang sesuai. Login membutuhkan akun yang tersedia pada database lingkungan tersebut.

## Penyimpanan dan Batasan

Format CSV, cakupan snapshot, dan batas ukuran file dijelaskan dalam [panduan ekspor dan backup](../docs/EXPORT_AND_BACKUP.md). Ekspor tidak tersedia saat daftar kosong atau masih ada penghapusan yang dapat diurungkan.

Ekspor CSV menambah plugin native `file_picker`. Setelah memperbarui dependency, hentikan aplikasi lalu jalankan ulang dengan `flutter run`; hot reload saja tidak mendaftarkan plugin native baru.

Backup data server dijalankan melalui CLI backend. Draft dan cache lokal perangkat tidak ikut dicadangkan. Simpan draft penting ke server sebelum berganti perangkat atau instalasi aplikasi.

Sesi dan data lokal menggunakan `FlutterSecureStorage`. Cache bulanan dan draft dipisahkan berdasarkan akun serta URL API. Cache mempertahankan data yang sudah dimuat saat koneksi gagal. Penyimpanan pengeluaran dan tagihan tetap membutuhkan respons server, dengan identitas retry untuk mencegah pencatatan ganda.

Riwayat mengambil tagihan dari server dan belum menyimpan relasi ke pengeluaran atau penanda porsi pribadi. Ringkasan tagihan lama menampilkan semua peserta tanpa label `Porsiku`.

## Belum Selesai

- [ ] Pemilih bulan/tahun langsung dan pintasan kembali ke bulan berjalan.
- [ ] Peninjauan transisi angka total saat header dipasang ulang atau berpindah bulan.
- [ ] Build baru dan konfirmasi penerapan fitur terbaru. Verifikasi yang tertunda menunggu arahan pengguna.

Backend sudah mengimplementasikan revokasi token, masa berlaku, dan pembatas login. Pengguna melaporkan migrasi dan pergantian password selesai, sedangkan deploy backend belum dikonfirmasi. Backup kunci lokal serta prosedur rotasi password berikutnya dijelaskan dalam [panduan rilis pribadi](../docs/PERSONAL_RELEASE.md).
