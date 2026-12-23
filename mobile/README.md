# Bonkuin Mobile

Aplikasi Flutter untuk mencatat pengeluaran harian, melihat laporan bulanan, dan membagi tagihan per peserta. State dikelola dengan `flutter_bloc`, nominal memakai Rupiah bulat, dan komponen antarmuka menggunakan tema Style 1B.

## Status Implementasi

Status per `2026-12-23`, mencakup persiapan APK pribadi.

- [x] Login dan penyimpanan sesi aman, logout server, serta penanganan respons `401`.
- [x] Layar pemuatan sesi dan tombol demo hanya pada debug.
- [x] Beranda dengan navigasi bulan, transaksi per tanggal, dan laporan kategori bulanan.
- [x] Tambah dan edit pengeluaran, kategori, catatan, dan pemilih tanggal.
- [x] Geser hapus dengan waktu `5` detik untuk `Urungkan`.
- [x] Draft pengeluaran baru dan pemulihan identitas request yang belum terkonfirmasi.
- [x] Cache bulanan terenkripsi per akun dan URL API, dengan data terakhir tetap tampil saat refresh gagal.
- [x] Split bill per item, peserta, pajak, ongkir, dan opsi menyimpan porsi pribadi.
- [x] Pemulihan draft split bill beserta key retry, tanggal percobaan pertama, dan kategori porsi pribadi.
- [x] Riwayat serta rincian tagihan tersimpan, pagination, refresh, dan retry.
- [x] Salin dan bagikan ringkasan per orang melalui menu berbagi perangkat dengan `share_plus`.
- [x] Konfigurasi signing rilis khusus, kunci lokal yang diabaikan Git, dan API HTTPS pada release.

Implementasi terbaru memerlukan backend yang telah diperbarui dan build mobile baru. Perubahan terakhir cache/draft serta fitur riwayat, berbagi, dan kategori belum menjalani tes atau build terbaru karena pengujian dihentikan atas arahan pengguna. Riwayat build dan pemeriksaan emulator untuk MVP tercatat terpisah dalam [status proyek](../docs/STATUS.md).

## Menjalankan Aplikasi

Gunakan Flutter yang mendukung versi Dart dalam [pubspec.yaml](./pubspec.yaml), yaitu `^3.14.3`.

```powershell
Set-Location mobile
flutter pub get
flutter run
```

Jika terminal sudah berada di `mobile/`, jalankan langsung dua perintah terakhir.

Alamat API bawaan adalah `https://bonkuin.vercel.app`, diatur oleh [ApiConfig](./lib/data/network/api_config.dart). Memilih API lain dilakukan saat menjalankan atau membuat build:

```powershell
flutter run --dart-define=BONKUIN_API_URL=https://alamat-api-tujuan
```

Pastikan API tujuan memiliki skema dan endpoint yang sesuai. Login membutuhkan akun yang tersedia pada database lingkungan tersebut.

## Penyimpanan dan Batasan

Sesi dan data lokal menggunakan `FlutterSecureStorage`. Cache bulanan dan draft dipisahkan berdasarkan akun serta URL API. Cache mempertahankan data yang sudah dimuat saat koneksi gagal. Penyimpanan pengeluaran dan tagihan tetap membutuhkan respons server, dengan identitas retry untuk mencegah pencatatan ganda.

Riwayat mengambil tagihan dari server dan belum menyimpan relasi ke pengeluaran atau penanda porsi pribadi. Ringkasan tagihan lama menampilkan semua peserta tanpa label `Porsiku`.

## Belum Selesai

- [ ] Pemilih bulan/tahun langsung dan pintasan kembali ke bulan berjalan.
- [ ] Peninjauan transisi angka total saat header dipasang ulang atau berpindah bulan.
- [ ] Build baru dan konfirmasi penerapan fitur terbaru. Verifikasi yang tertunda menunggu arahan pengguna.

Backend sudah mengimplementasikan revokasi token, masa berlaku, dan pembatas login. Penerapannya masih memerlukan migrasi dan deploy. Backup kunci lokal serta langkah rotasi password dijelaskan dalam [panduan rilis pribadi](../docs/PERSONAL_RELEASE.md).
