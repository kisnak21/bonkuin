# Device Access Implementation Plan

> **For agentic workers:** Use `executing-plans` to implement this plan sequentially in the current workspace. User instructions prohibit further automated tests and take precedence over testing steps in skills.

**Goal:** Hubungkan HP sekali, lalu buka Bonkuin tanpa PIN atau request login harian sambil mempertahankan data server.

**Architecture:** Record koneksi per API disimpan atomik melalui FlutterSecureStorage. Endpoint setup menerbitkan sesi perangkat 365 hari dari kode pemulihan, dan refresh memperpanjang token yang sama di latar belakang. Skema database serta repository transaksi tetap digunakan.

**Tech Stack:** Flutter/Dart, FlutterSecureStorage, Next.js Route Handlers, Drizzle, Neon.

**Spec:** [desain akses perangkat](../specs/2026-12-26-device-access-design.md).

## Global Constraints

- Tidak ada PIN/password pada alur produksi atau lock ketika masuk latar belakang.
- Tidak ada migrasi database, dependency baru, atau kredensial di APK/log/Git.
- Sesi perangkat 365 hari, refresh dalam 30 hari terakhir, tanpa menahan pembukaan Beranda.
- Tanpa tes/analyze/typecheck/lint/build; verifikasi melalui peninjauan kode/diff dan format Dart.
- Pertahankan perubahan lokal pengguna dan data akun/transaksi.

## Review Focus

- Respons setup hilang: retry memakai token dan kode yang sama tanpa merotasi lagi.
- Setup ditolak: instalasi bersih kembali ke form kode; record lama dipulihkan.
- Token dicabut atau kedaluwarsa: hubungkan ulang; jangan mengubahnya menjadi sesi offline yang sah di server.
- Respons 401 atau refresh terlambat: jangan menimpa record koneksi baru.
- Penyimpanan lokal gagal: jangan menganggapnya instalasi baru atau menghapus vault lama.

### Task 1: API perangkat

- [x] Ekspor helper lock, lookup Bearer, pembatas setup, dan error privat dari `backend/src/lib/personal-access-handler.ts`.
- [x] Tambahkan `backend/src/lib/device-access-handler.ts`: `handleDeviceAccessSetup(Request)` dan `handleDeviceAccessRefresh(Request)`, validasi ketat, lock akun, expiry 365 hari, dan retry token yang sama.
- [x] Tambahkan route `backend/src/app/api/access/device/setup/route.ts` dan `refresh/route.ts` dengan runtime nodejs dan force-dynamic.
- [x] Tinjau jalur kode salah, retry setelah commit, reset/logout, serta request refresh yang bersamaan dengan setup. Login password ditolak setelah record akses pribadi ada, meskipun PIN telah dikosongkan.

### Task 2: Koneksi persisten dan pembukaan otomatis

- [x] Buat `mobile/lib/data/storage/device_connection_storage.dart`: record koneksi tervalidasi, penulisan berurutan, rollback, serta pembaruan bersyarat pada token.
- [x] Buat `mobile/lib/features/device_access/device_access_controller.dart`: initialize lokal, connect/retry, konfirmasi kode, penanganan 401, dan refresh latar belakang.
- [x] Buat gate serta layar koneksi tanpa PIN di `mobile/lib/features/device_access/`.
- [x] Alihkan produksi `mobile/lib/app/app.dart` dari AccessController PIN ke DeviceAccessController; pertahankan jalur repository injeksi yang sudah ada. Refresh juga dipicu oleh foreground dan keberhasilan request terautentikasi.

### Task 3: Sambutan dan dokumentasi

- [x] Tampilkan sambutan singkat di Beranda dan sembunyikan tombol Kunci/Keluar pada alur produksi.
- [x] Perbarui komentar panduan awal agar sesuai gate koneksi perangkat.
- [x] Dokumentasikan setup sekali, auto-entry, pembaruan sesi, kompatibilitas backup, dan kebutuhan deploy/APK baru.
- [x] Format Dart, tinjau diff serta state/race, dan siapkan commit hanya perubahan tugas ini. Peninjauan independen beserta perbaikan temuan selesai; runtime dan build baru belum diperiksa.
