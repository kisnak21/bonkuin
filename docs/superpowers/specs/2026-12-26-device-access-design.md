# Akses otomatis perangkat Bonkuin

Pengguna memilih tetap menyimpan data di server, menghubungkan HP sekali, lalu langsung masuk otomatis pada pembukaan berikutnya. Tujuannya menghapus waktu tunggu dan pengisian PIN/login harian. Persetujuan pilihan ini melanjutkan permintaan implementasi pengguna; tidak ada perubahan ke penyimpanan utama lokal.

## Pilihan pendekatan

- Dipilih: koneksi perangkat persisten di penyimpanan aman HP, memakai API dan akun lama. Beranda dibuka dari identitas lokal tanpa menunggu request autentikasi.
- Tidak dipilih: data hanya di HP. Pendekatan ini menghilangkan aktivasi, tetapi memerlukan migrasi data utama dan backup perangkat terpisah.

## Perilaku

Instalasi baru menerima kode aktivasi/pemulihan sekali. Tidak ada form PIN atau password pada alur produksi. Setelah koneksi berhasil, aplikasi menampilkan kode pemulihan pengganti untuk disimpan, lalu panduan ringkas yang sudah ada. Beranda menampilkan `Welcome!` dan `Jangan lupa catat pengeluaran hari ini, biar tahu uangmu habis ke mana.` tanpa halaman sambutan tambahan.

Pembukaan berikutnya dan kembali dari latar belakang tidak meminta kode, PIN, atau request login. Tidak ada tombol Kunci/Keluar pada Beranda produksi. Token perangkat disimpan bersama profil dan masa berlakunya dalam satu record FlutterSecureStorage per API. Cache serta draft tetap memakai ID akun/API yang sama. Vault PIN lama tidak dihapus otomatis.

## API dan sesi

Gunakan tabel `api_tokens` dan `personal_access` yang sudah ada; tidak menambah migrasi database atau dependency. Endpoint baru `POST /api/access/device/setup` menerima access ID, token acak 32 byte buatan perangkat, kode pemulihan baru, dan kode sebelumnya atau Bearer lama yang masih valid. Identitas, token, serta kode disimpan sebelum request. Retry dengan materi yang sama hanya mengembalikan koneksi yang masih terdaftar dan berlaku; token yang sudah dicabut tidak diterbitkan kembali melalui retry.

Setup mempertahankan akun/transaksi, memutar identitas/kode pemulihan, mengosongkan PIN server, serta mencabut sesi sebelumnya dengan lock akun yang sama seperti alur PIN. Login password lama ditolak setelah record akses pribadi ada. Hash token tetap disimpan di server. Masa berlaku sesi perangkat 365 hari; `POST /api/access/device/refresh` memperpanjang token yang sama ketika aplikasi dipakai pada 30 hari terakhir masa berlaku. Pembukaan, kembali ke foreground, dan keberhasilan request API dapat memicu pembaruan di latar belakang setelah Beranda terbuka, sehingga kegagalan startup dapat dicoba lagi dan respons hilang tidak memutus koneksi lokal. Sesi yang sudah dicabut atau kedaluwarsa perlu dihubungkan ulang.

Penolakan pasti pada percobaan setup pertama memulihkan record sebelumnya atau membersihkan record percobaan baru. Hasil request yang belum pasti dipertahankan untuk retry. Respons 401 lama tidak membatalkan sesi baru. Kredensial tidak ditanam dalam APK, dimasukkan ke Git, atau dicetak ke log.

## Penerapan dan batas verifikasi

Backend dengan dua endpoint baru harus dideploy sebelum APK baru dipakai. Kode aktivasi hasil reset sebelumnya dapat dipakai selama belum diganti. Backup server tetap mengecualikan sesi; setelah restore, perangkat perlu terhubung ulang.

Ikuti arahan pengguna: tanpa tes otomatis, analyze, typecheck/lint, atau build tambahan. Tinjau kode/diff, format Dart, perbarui docs, lalu commit perubahan yang sudah ditinjau. Deploy dan build APK tidak dijalankan tanpa arahan berikutnya. Jangan menyertakan perubahan lokal pengguna yang sudah ada.
