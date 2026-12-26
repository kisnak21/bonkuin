# Bonkuin

Aplikasi mobile pribadi berbahasa Indonesia untuk mencatat pengeluaran dan menghitung split bill proporsional. Repository ini berisi Flutter mobile, Next.js App Router API, Drizzle ORM, dan Neon PostgreSQL.

## Dokumentasi

- [Status proyek](./docs/STATUS.md) mencatat fitur selesai, pekerjaan yang belum dikerjakan, serta penerapan dan verifikasi yang masih tertunda.
- [PRD](./prd.md) menjelaskan kebutuhan produk, skema database, dan kontrak API.
- [README mobile](./mobile/README.md) menjelaskan fitur dan cara menjalankan aplikasi.
- [Panduan rilis pribadi](./docs/PERSONAL_RELEASE.md) menjelaskan migrasi, rotasi password, signing lokal, dan pembuatan APK.
- [Ekspor dan backup](./docs/EXPORT_AND_BACKUP.md) menjelaskan CSV bulanan, backup data server terenkripsi, dan pemulihan ke database kosong.
- [Akses otomatis perangkat](./docs/DEVICE_ACCESS.md) menjelaskan hubungkan HP sekali, langsung masuk berikutnya, serta pemulihan koneksi.
- [Arsip PIN dan pemulihan](./docs/PIN_ACCESS.md) mencatat alur APK lama dan reset operasional akses.
- [Identitas dan panduan pertama](./docs/BRANDING_AND_FIRST_USE.md) menjelaskan ikon Bonkuin, nama aplikasi, dan pengenalan fitur satu layar.
- [APK release 1.0.0](./docs/ANDROID_RELEASE_1.0.0.md) mencatat paket pribadi yang sudah dibuild, signing, checksum, dan status pemasangan.
- [Desain awal](./docs/superpowers/specs/) dan [rencana implementasi awal](./docs/superpowers/plans/) menjadi arsip tahap MVP.

## Status per 26 Desember 2026

| Bagian | Status implementasi | Commit |
| --- | --- | --- |
| UI mobile, kalkulator, dan laporan bulanan | Selesai | `38ac789` |
| Backend dan API MVP | Selesai, deploy MVP sudah tercatat | `8448d6c`, `bc55563` |
| Integrasi mobile dengan API | Selesai, pemeriksaan emulator sudah tercatat | `5dff684` |
| Pencegahan simpan ganda saat retry | Selesai di repository | `c3fe637` |
| Pilih tanggal, edit, dan urungkan hapus | Selesai di repository | `a9dec2c` |
| Cache bulanan dan pemulihan draft | Selesai di repository | `816fe96` |
| Riwayat split bill, berbagi, dan kategori porsi pribadi | Selesai di repository | `da741d9` |
| Sesi berbatas waktu, logout server, pembatas login, dan demo hanya pada debug | Selesai di repository | `51d44f5` |
| Draft pengeluaran manual dengan identitas retry | Selesai di repository | `8accd7a` |
| Signing Android khusus rilis dan HTTPS | Konfigurasi selesai, kunci lokal sudah dibuat | `28f6230`, `51d44f5` |

APK release pribadi `1.0.0+2` berhasil dibuild pada `2026-12-25`; signature dan metadata sudah diperiksa. Pengguna memasangnya di HP dan melaporkan masalah akses. Kode aktivasi baru diterbitkan atas izin pengguna setelah backup pada `2026-12-26`, dengan seluruh data akun/transaksi tetap sama. Tes otomatis serta alur fitur terbaru belum diperiksa ulang oleh agent.

Sumber mobile produksi kini menghubungkan HP sekali dengan kode aktivasi/pemulihan, lalu langsung membuka Beranda tanpa PIN, password, atau request login harian. Transaksi tetap di server dan memakai ID akun yang sama. Endpoint perangkat perlu dideploy sebelum APK baru dibuild/dipakai; APK yang sudah dibagikan belum memuat perubahan ini. Detail ada pada [akses otomatis perangkat](./docs/DEVICE_ACCESS.md).

Ikon launcher memakai simbol struk Bonkuin dan nama tampilannya `Bonkuin`. Panduan satu layar memperkenalkan Catat, Split Bill, serta riwayat/CSV setelah akses pertama; panduan bisa dilewati. Resource dan kode sudah masuk APK release yang berhasil dibuild, sedangkan tampilan/runtime perangkat belum diperiksa.

Konfirmasi hapus transaksi, ekspor CSV bulanan, serta CLI backup/pemulihan sudah ditambahkan. Backup format 1 dan 2 berhasil dibuat dan dibuka. Migrasi database, pergantian password, serta deploy backend PIN dilaporkan selesai oleh pengguna. Deploy endpoint perangkat, build/pemasangan APK pengganti, backup kunci ke tempat aman, dan verifikasi pemulihan masih tertunda. Pekerjaan lanjutan mencakup pemilih bulan langsung serta monitoring error. Rinciannya ada di [status proyek](./docs/STATUS.md).

## Menjalankan Backend

Gunakan Bun dan siapkan `backend/.env.local` berdasarkan [contoh environment](./backend/.env.example). Nilai koneksi database diisi untuk lingkungan yang dituju.

```powershell
Set-Location backend
bun install
bun run --bun dev
```

Database harus sudah memiliki skema yang diperlukan. Untuk database baru, konfigurasi Drizzle dan script seed tersedia melalui `db:push` dan `db:seed`. Untuk database yang sudah memiliki lima tabel MVP, perubahan idempotensi tersedia di [001_idempotency_requests.sql](./backend/sql/001_idempotency_requests.sql). Memasang dependency atau menjalankan server tidak otomatis menerapkan perubahan skema.

## Menjalankan Mobile

```powershell
Set-Location mobile
flutter pub get
flutter run
```

Alamat API bawaan adalah `https://bonkuin.vercel.app`. Gunakan `--dart-define=BONKUIN_API_URL=...` untuk memilih lingkungan lain, seperti dijelaskan dalam [README mobile](./mobile/README.md).

Seed akun server awal membutuhkan `SEED_USER_PASSWORD` eksplisit sepanjang `12..256` karakter untuk kompatibilitas bootstrap lama. Antarmuka produksi menghubungkan HP sekali dengan kode dari `db:prepare-pin` atau kode pemulihan terbaru. Form login dan demo lama hanya tersisa pada dependency override pengembangan.
