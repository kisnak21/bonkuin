# Persiapan Rilis Pribadi Bonkuin

Diperbarui pada `2026-12-26`. Target saat ini adalah APK untuk penggunaan pribadi. APK release `1.0.0+2` sudah dibuat, dipasang di HP menurut pengguna, dan mengalami masalah akses. Sumber kini memakai koneksi perangkat otomatis; deploy serta build APK pengganti belum dijalankan. Tes otomatis dan analyze tidak dijalankan. Detail artifact lama ada pada [catatan APK 1.0.0](./ANDROID_RELEASE_1.0.0.md).

Pembaruan `2026-12-26`: hubungkan HP sekali, lalu langsung masuk tanpa PIN/login harian. Deploy endpoint `/api/access/device/setup` dan `/api/access/device/refresh`, lalu build APK baru dengan signing yang sama. Tidak ada migrasi tambahan setelah skema akses pribadi tersedia. Ikuti [panduan koneksi perangkat](./DEVICE_ACCESS.md). Bagian login/password dan sesi 30 hari di bawah mencatat alur lama serta bootstrap operasional; sesi perangkat baru berlaku 365 hari dan diperpanjang otomatis ketika dipakai dalam 30 hari terakhir.

Commit terkait adalah `51d44f5` untuk sesi dan pembatas login, `8accd7a` untuk pemulihan pengeluaran manual, serta `28f6230` untuk konfigurasi signing.

Pemeriksaan debugging lanjutan pada `2026-12-23` berhasil menjalankan build debug, memasang APK, dan membuka aplikasi pada emulator Android 16 setelah perbaikan cache Kotlin. Pemeriksaan ini tidak menjalankan tes otomatis, build release, migrasi, atau deploy, dan tidak memverifikasi alur backend terbaru.

## Perilaku yang Berubah

- Token baru berlaku `30` hari. `SESSION_TTL_DAYS` menerima bilangan bulat `1..90`. Token lama dengan `expires_at = null` mengikuti batas yang sama sejak waktu pembuatannya.
- Logout mencabut token di server sebelum menghapus sesi perangkat. Jika jaringan atau server gagal, pengguna tetap login dan dapat mencoba keluar kembali. Respons `401` dari API membersihkan sesi tanpa mengirim logout berulang.
- Login dibatasi menjadi `10` percobaan per email dan `30` per alamat IP dalam jendela `15` menit, termasuk percobaan yang berhasil. Counter berada di database dan pembaruan bersamaan diproses secara atomik. Respons pembatasan adalah `429` dengan header `Retry-After`.
- Alamat IP hanya diambil dari header yang ditetapkan Vercel saat `VERCEL=1`. Host lain memakai bucket bersama sampai integrasi proxy tepercaya ditambahkan. Email dan alamat IP tidak disimpan sebagai teks dalam key counter. Counter kedaluwarsa lebih dari sehari dibersihkan secara bertahap.
- Tombol demo hanya tersedia pada build debug. Seed tidak lagi memakai password default dan membutuhkan `SEED_USER_PASSWORD` sepanjang `12..256` karakter yang diisi sendiri.
- Draft pengeluaran baru menyimpan nominal, kategori, catatan, tanggal, dan identitas retry per akun serta URL API. Identitas request harus tersimpan di perangkat sebelum pengiriman. Bila penyimpanan lokal gagal, request belum dikirim dan form menampilkan pesan untuk mencoba kembali.
- Jika form ditutup saat request berlangsung, identitas retry tetap disimpan sampai hasil bisa dikonfirmasi melalui form. Form edit pengeluaran tetap memperbarui ID lama dan tidak memakai draft pengeluaran baru.
- Build release hanya menerima alamat API HTTPS. Respons JSON API menggunakan `Cache-Control: no-store`. Ukuran JSON dibatasi `4 MiB`, dengan batas khusus login `4 KiB`.

## Penerapan Backend

1. Terapkan [001_idempotency_requests.sql](../backend/sql/001_idempotency_requests.sql) jika tabelnya belum ada, lalu [002_login_rate_limits.sql](../backend/sql/002_login_rate_limits.sql) pada database tujuan.
2. Konfigurasikan `DATABASE_URL`, `DATABASE_URL_UNPOOLED`, dan `SESSION_TTL_DAYS`. Contoh tersedia dalam [backend/.env.example](../backend/.env.example).
3. Deploy backend yang memuat `/api/logout`, pembatas login, dan fitur sebelumnya. Login membutuhkan tabel `login_rate_limits`; deploy tanpa migrasi tersebut akan membuat login gagal.
4. Isi `SEED_USER_EMAIL` dan password pribadi yang baru dalam environment lokal yang diabaikan Git. Untuk akun lama, jalankan perintah rotasi secara sengaja setelah memilih database tujuan:

```powershell
Set-Location backend
bun --env-file=.env.local run db:rotate-password
```

Perintah tersebut memperbarui password dan mencabut seluruh token akun itu dalam satu transaksi. Akun yang tidak ditemukan tidak diubah. Untuk membuat akun baru, gunakan `db:seed`; menjalankan seed ulang mempertahankan password akun yang sudah ada.

Pengguna sudah melaporkan migrasi database dan pergantian password baru selesai, lalu deploy backend terbaru pada `2026-12-25` setelah implementasi PIN. Versi live, kredensial, dan pencabutan token lama tidak diperiksa ulang oleh agent.

Ikon launcher dan label kini memakai identitas Bonkuin; panduan satu layar muncul pada pemakaian pertama versi baru. Resource native perlu masuk ke build mobile berikutnya. Detail sumber ikon dan alur panduan ada pada [identitas dan pemakaian pertama](./BRANDING_AND_FIRST_USE.md).

## Signing APK Pribadi

Konfigurasi Gradle membaca `mobile/android/key.properties`. File tersebut dan keystore diabaikan Git. File lokal berikut sudah dibuat pada workspace ini:

- `mobile/android/app/bonkuin-release.jks`
- `mobile/android/key.properties`

Simpan salinan aman kedua file di luar workspace sebelum mengandalkan build rilis untuk pemakaian harian. Password tidak dicetak ke terminal dan tidak dimasukkan ke dokumentasi. Kunci yang sama diperlukan untuk memperbarui APK pribadi berikutnya.

Pada workspace baru, pulihkan file signing tersebut. [key.properties.example](../mobile/android/key.properties.example) menunjukkan formatnya. Path `storeFile` relatif terhadap `mobile/android/app`, atau dapat berupa path absolut. Debug tetap memakai konfigurasi debug. Build release tidak memakai kunci debug sebagai fallback.

APK versi `1.0.0+2` sudah dibuat. Perintah umum untuk membuat paket release berikutnya:

```powershell
Set-Location mobile
flutter build apk --release --dart-define=BONKUIN_API_URL=https://bonkuin.vercel.app
```

Build pada `2026-12-25` memakai tambahan `--no-pub` agar dependency yang sudah tersedia dipakai tanpa mengubah lockfile. Output berada di `mobile/build/app/outputs/flutter-apk/app-release.apk`, dengan salinan `.backups/releases/Bonkuin-1.0.0+2.apk`. Jika APK debug dengan application ID yang sama sudah terpasang, Android tidak dapat memperbaruinya memakai kunci signing baru. Pastikan transaksi/draft penting sudah tersimpan ke server dan kode pemulihan terbaru dari aplikasi sudah disimpan sebelum mengganti instalasi; uninstall menghapus data lokal aplikasi.

## Pekerjaan Lanjutan

Ekspor CSV bulanan dan CLI backup/pemulihan data server sudah ditambahkan. Backup pertama telah dibuat dan dibuka kembali, sedangkan pemulihan ke database lain belum dijalankan. Langkah pemakaian serta cakupannya ada pada [panduan ekspor dan backup](./EXPORT_AND_BACKUP.md). Monitoring error produksi dan pemilih bulan langsung menjadi pekerjaan berikutnya. Pendaftaran akun publik serta persiapan listing toko aplikasi berada di luar target penggunaan pribadi saat ini. Daftar lengkap ada pada [STATUS.md](./STATUS.md).

Referensi implementasi signing mengikuti [panduan Flutter](https://docs.flutter.dev/deployment/android). Perlakuan header IP mengikuti [dokumentasi request headers Vercel](https://vercel.com/docs/headers/request-headers).
