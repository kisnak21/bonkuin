# Hubungkan HP sekali, lalu langsung masuk

Status sumber per `2026-12-26`. Pengguna memilih tetap menyimpan transaksi di server dan menghapus PIN/login harian. Implementasi baru memakai koneksi perangkat persisten. Backend baru belum dideploy dan APK pengganti belum dibuild; APK `1.0.0+2` yang sudah dibagikan masih memakai PIN.

## Alur penggunaan

1. Pada pemasangan pertama versi ini, masukkan kode aktivasi/pemulihan terbaru yang masih aktif melalui `Hubungkan catatan`. Tidak ada pembuatan PIN atau password.
2. Simpan kode pemulihan pengganti yang ditampilkan aplikasi, lalu konfirmasi penyimpanannya. Kode sebelumnya sudah diganti.
3. Panduan ringkas muncul sekali per akun/API dan bisa dilewati seperti sebelumnya.
4. Pembukaan berikutnya langsung masuk Beranda dari koneksi lokal. Kembali dari latar belakang juga tidak mengunci aplikasi. Tidak ada tombol Kunci/Keluar pada Beranda produksi.

Beranda menampilkan `Welcome!` dengan pesan `Jangan lupa catat pengeluaran hari ini, biar tahu uangmu habis ke mana.` Pesan berada di dalam Beranda, tanpa layar sambutan harian tambahan.

Data utama tetap berada di server. Cache bulanan, draft, riwayat split bill, ekspor CSV, serta ID akun/API menggunakan penyimpanan yang sama. Menyimpan atau mengubah transaksi tetap membutuhkan API; membuka Beranda tidak menunggu request autentikasi. Perangkat yang masih mempunyai sesi login lama yang valid dapat dihubungkan otomatis. Vault PIN lama tidak dihapus atau dibuka tanpa PIN; pembaruan dari versi PIN membutuhkan kode terbaru sekali.

## Penerapan

Deploy backend yang memuat dua endpoint di bawah sebelum memakai APK baru. Skema yang dibutuhkan tetap `api_tokens`, `personal_access`, dan `login_rate_limits` yang sudah ada; tidak ada migrasi database atau dependency baru.

- `POST /api/access/device/setup`: body ketat berisi `access_id` (32 karakter hex), `device_token` (64 karakter hex), `recovery_code` baru, dan `previous_recovery_code`. Sesi Bearer lama yang masih valid dapat menggantikan kode sebelumnya untuk migrasi otomatis.
- `POST /api/access/device/refresh`: body `{}` dan Bearer koneksi yang masih berlaku.
- Respons keduanya: `{ token, expires_at, user: { id, name, email } }`.

Kode aktivasi hasil reset sebelumnya dapat dipakai selama belum diganti oleh setup/pemulihan lain. Jika sudah pernah dipakai pada APK PIN, gunakan kode pemulihan pengganti yang ditampilkan APK itu. Bila kode aktif sudah tidak dimiliki, reset operasional yang disengaja tetap tersedia dalam [panduan akses lama](./PIN_ACCESS.md#bila-pin-dan-kode-sama-sama-hilang).

Menghubungkan HP mempertahankan akun/transaksi, memutar identitas dan kode pemulihan, mengosongkan PIN server, serta mencabut sesi sebelumnya. Dengan demikian, menghubungkan perangkat lain memerlukan kode terbaru dan memutus akses perangkat sebelumnya. Login password lama ditolak begitu record akses pribadi sudah disiapkan, termasuk setelah beralih ke koneksi perangkat. Password seed tetap tersedia hanya untuk bootstrap akun sebelum akses pribadi disiapkan.

## Masa berlaku dan pembaruan otomatis

Koneksi perangkat berlaku 365 hari. Ketika memasuki 30 hari terakhir masa berlaku, aplikasi mencoba memperpanjang token yang sama di latar belakang menjadi 365 hari dari waktu pembaruan. Pemicu pembaruan adalah pembukaan, kembali ke foreground, atau request API terautentikasi yang berhasil, sehingga kegagalan jaringan saat startup dapat dicoba lagi dalam pemakaian berikutnya. Request pembaruan yang sedang berjalan tidak digandakan. Beranda dibuka lebih dahulu; tidak ada request login pada setiap pembukaan. Masa berlaku sesi PIN/password lama tetap mengikuti `SESSION_TTL_DAYS` dan tidak berubah.

Jika pembaruan berhasil di server tetapi respons atau penulisan lokal terputus, tokennya tetap sama sehingga pembaruan dapat dicoba lagi. Kegagalan jaringan tidak menghapus koneksi lokal. Token yang benar-benar sudah dicabut atau kedaluwarsa harus dihubungkan kembali dengan kode terbaru; respons HTTP 401 tidak dianggap sebagai otorisasi offline pada server.

## Penyimpanan dan retry

Token acak, profil, masa berlaku, dan kode pemulihan disimpan dalam satu record `FlutterSecureStorage` per URL API. Bearer request transaksi berada dalam memori. Tidak ada PIN mentah, kredensial yang ditanam di APK, atau nilai token/kode yang dicetak ke log.

Identitas, token perangkat, dan kode baru disimpan sebelum request setup. Jika jawabannya hilang, `Coba hubungkan lagi` atau pembukaan ulang melanjutkan materi setup yang sama. Server hanya mengembalikan token setup yang masih tercatat dan berlaku; retry tidak menerbitkan kembali token yang sudah dicabut.

Penolakan pasti pada percobaan pertama memulihkan record sebelumnya atau membuang hanya record percobaan baru. Hasil yang belum pasti dipertahankan. Refresh dan penandaan koneksi yang dicabut memakai pemeriksaan token serta antrean penulisan, agar respons lama tidak menimpa koneksi pengganti. Respons 401 lama juga tetap dilindungi oleh generation sesi pada klien API.

## Backup dan status verifikasi

Format backup server tidak berubah. `personal_access` tetap masuk format 2; token koneksi perangkat, seperti sesi lain, tidak dicadangkan. Setelah restore, hubungkan HP lagi memakai kode terbaru sesuai snapshot atau reset yang disengaja. Cache, draft, serta record koneksi lokal tidak ikut dalam backup server.

Perubahan ditinjau melalui kode/diff dan format Dart. Tes otomatis, analyze, typecheck/lint, build, migrasi, reset tambahan, serta deploy tidak dijalankan untuk fitur ini. Pembukaan ulang, kembali dari latar belakang, setup/refresh/revokasi, dan kecepatan aktual di HP belum diperiksa lewat runtime. Build APK `1.0.0+2` sebelumnya bukan bukti verifikasi alur baru.
