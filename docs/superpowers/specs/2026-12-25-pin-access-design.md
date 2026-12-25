# PIN dan pemulihan akses pribadi

Alur produk disetujui pengguna pada 2026-12-25: buat PIN enam angka dan konfirmasi pada pemakaian pertama, masukkan PIN pada pembukaan berikutnya, kunci saat meninggalkan aplikasi, jeda percobaan salah, dan kode pemulihan untuk instalasi ulang/pergantian HP. Pengguna meminta langsung dikerjakan; rincian implementasi berikut merupakan keputusan teknis.

## Pendekatan

PIN lokal di depan login lama tetap membutuhkan email/password ketika sesi habis. Menghapus autentikasi server akan membuka data pribadi. Pilihan implementasi: identitas akses acak yang tersimpan di perangkat, PIN untuk membuka vault lokal serta menerbitkan sesi server, dan kode pemulihan terpisah untuk menghubungkan kembali data lama. Tidak ada email/password dalam alur mobile produksi.

## Server dan kepemilikan

- Pertahankan `users.id` dan seluruh transaksi. Tambahkan `personal_access`: user ID, access ID acak, hash PIN, hash kode pemulihan, waktu pembuatan/perubahan. PIN di-hash memakai implementasi scrypt yang sudah ada; kode pemulihan acak 32 byte disimpan sebagai hash SHA-256.
- `POST /api/access/setup` menerima access ID baru, PIN, kode pemulihan baru, serta kode pemulihan lama bila memulihkan. Pembuatan pertama dapat memakai Bearer sesi lama yang masih valid. Tidak ada pendaftaran pemilik database secara anonim.
- Instalasi bersih memerlukan kode aktivasi/pemulihan sekali. CLI pemilik `db:prepare-pin` menyiapkan kode untuk akun lama tanpa memasukkannya ke APK atau mencetaknya. CLI tidak menimpa akses yang sudah ada tanpa `--reset` eksplisit.
- `POST /api/access/unlock` memeriksa access ID dan PIN lalu mengeluarkan Bearer token dengan masa sesi yang sudah berlaku. Rate limit server berlaku per identitas akses dan IP tepercaya.
- Setup/pemulihan memakai satu transaksi dengan lock akun, mencabut sesi lama, serta memutar access ID dan kode pemulihan. Retry dengan access ID, PIN, dan kode baru yang sama mengembalikan sesi tanpa memutar kode lagi.
- Login password lama ditolak setelah PIN aktif. Skema lama dan CLI rotasi password tetap ada untuk kompatibilitas operasional; layar login lama hanya tersisa untuk dependency override lama.
- Error akses tidak mencetak body, PIN, kode, token, atau parameter SQL.

## Perangkat

- Tambahkan vault per URL API di `FlutterSecureStorage`. Payload mengenakan AES-256-GCM dari paket `cryptography`, dengan kunci PBKDF2-HMAC-SHA256 dari PIN, salt acak, nonce baru per penulisan, dan version/AAD tetap. Tidak menyimpan PIN mentah. Gunakan parameter tetap 600.000 iterasi, 256 bit; operasi derivasi tidak memblokir antarmuka.
- Payload memuat access ID, kode pemulihan, user/token terakhir, penanda kode sudah disimpan, dan provisioning tertunda. Provisioning dicatat sebelum request, sehingga timeout/restart bisa dicoba ulang dengan identitas yang sama. Simpan salinan vault lama selama pemulihan; kembalikan pada penolakan definitif tanpa perubahan server.
- Setelah lima PIN salah, beri jeda 30 detik; blok selanjutnya 60, 300, lalu 900 detik. Counter/jeda bertahan setelah restart. Kesalahan storage gagal tertutup, bukan dianggap instalasi baru.
- PIN benar membuka vault. Saat online, PIN memperbarui sesi ke server; hanya gangguan koneksi yang boleh memakai user/token tersimpan untuk melihat cache. Respons penolakan kredensial tidak memakai fallback offline.
- Sesi API produksi berada dalam memori. Token lama dibaca hanya untuk migrasi; dibersihkan setelah setup selesai tersimpan. Tidak ada kredensial tetap dalam APK.
- Overlay kunci ditempatkan di atas Navigator, menutup seluruh route dan semantics saat inactive/hidden/paused. State form/navigation dipertahankan. Epoch operasi mencegah respons terlambat membuka aplikasi setelah dikunci.
- Kode pemulihan ditampilkan setelah setup/pemulihan dan perlu dikonfirmasi sudah disimpan sebelum Beranda. Tombol `Lupa PIN / Ganti HP` memakai kode lama dan PIN baru. Tombol keluar menjadi `Kunci aplikasi`; tidak menghapus vault.

## Backup dan penerapan

Backup data format 2 menyertakan `personal_access`. Pembaca tetap menerima arsip format 1; envelope enkripsi tetap versi 1. Pemulihan mensyaratkan semua delapan tabel kosong. Arsip lama memerlukan CLI aktivasi setelah dipulihkan. Kunci signing, kode pemulihan plaintext, serta vault perangkat tetap tidak masuk arsip server.

Urutan penerapan: migrasi SQL baru, deploy backend, kemudian mobile. Perubahan ini menyiapkan kode dan panduan; tidak menjalankan migrasi/deploy/database reset, tes otomatis, analyze, atau build sesuai batas sesi. Perubahan `mobile/pubspec.lock` pengguna yang sudah ada harus dipertahankan.
