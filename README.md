# Bonkuin

Aplikasi mobile pribadi berbahasa Indonesia untuk mencatat pengeluaran dan menghitung split bill proporsional. Repository ini berisi Flutter mobile, Next.js App Router API, Drizzle ORM, dan Neon PostgreSQL.

## Dokumentasi

- [Status proyek](./docs/STATUS.md) mencatat fitur selesai, pekerjaan yang belum dikerjakan, serta penerapan dan verifikasi yang masih tertunda.
- [PRD](./prd.md) menjelaskan kebutuhan produk, skema database, dan kontrak API.
- [README mobile](./mobile/README.md) menjelaskan fitur dan cara menjalankan aplikasi.
- [Desain awal](./docs/superpowers/specs/) dan [rencana implementasi awal](./docs/superpowers/plans/) menjadi arsip tahap MVP.

## Status per 15 Desember 2026

| Bagian | Status implementasi | Commit |
| --- | --- | --- |
| UI mobile, kalkulator, dan laporan bulanan | Selesai | `38ac789` |
| Backend dan API MVP | Selesai, deploy MVP sudah tercatat | `8448d6c`, `bc55563` |
| Integrasi mobile dengan API | Selesai, pemeriksaan emulator sudah tercatat | `5dff684` |
| Pencegahan simpan ganda saat retry | Selesai di repository | `c3fe637` |
| Pilih tanggal, edit, dan urungkan hapus | Selesai di repository | `a9dec2c` |
| Cache bulanan dan pemulihan draft | Selesai di repository | `816fe96` |
| Riwayat split bill, berbagi, dan kategori porsi pribadi | Selesai di repository | `da741d9` |

Perbaikan terbaru masih memerlukan konfirmasi penerapan skema idempotensi, deploy backend, dan build mobile baru. Perubahan terakhir cache/draft dan fitur riwayat belum diuji ulang. Pengujian dihentikan atas arahan pengguna.

Pekerjaan yang belum diimplementasikan mencakup revokasi dan masa berlaku token, pembatasan percobaan login, pembatasan tombol demo, signing rilis Android, layar pemuatan sesi, pemilih bulan langsung, serta logging dan alert error. Rinciannya ada di [status proyek](./docs/STATUS.md).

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

Akun demo hasil seed tersedia melalui tombol `Isi akun demo`. Pembatasan tombol demo dan rotasi kredensial masih tercatat sebagai pekerjaan rilis yang belum selesai.
