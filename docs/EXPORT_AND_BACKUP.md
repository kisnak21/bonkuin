# Ekspor dan Backup Data

## Ekspor CSV Bulanan

Di Beranda, pilih bulan lalu tekan `Ekspor CSV`. Panel menampilkan jumlah transaksi dan total yang akan diekspor. Pilih `Simpan file` untuk menentukan lokasi melalui pemilih file perangkat, atau `Bagikan` untuk memakai aplikasi lain.

Nama file awal adalah `bonkuin-pengeluaran-YYYY-MM.csv`. Kolomnya adalah `id`, `tanggal`, `kategori`, `catatan`, `nominal_rupiah`, dan `sumber`. Tanggal memakai `YYYY-MM-DD`, nominal berupa Rupiah bulat tanpa pemisah ribuan, dan sumber memakai `manual` atau `split_bill`. Baris diurutkan berdasarkan tanggal lalu ID menaik.

CSV memakai delimiter koma, akhir baris CRLF, dan UTF-8 dengan BOM. Tanda kutip digandakan dan setiap sel dibungkus tanda kutip, termasuk catatan dengan koma atau baris baru. Catatan yang berpotensi menjadi rumus spreadsheet diberi awalan apostrof pada hasil ekspor.

Ekspor mengambil salinan daftar yang sedang tampil saat panel dibuka. Data terakhir di perangkat tetap dapat diekspor ketika offline, disertai keterangan pada panel jika data belum mutakhir atau sedang diperbarui. Perubahan daftar sesudah panel terbuka tidak mengubah file yang sedang diekspor.

Ekspor tidak tersedia saat daftar kosong atau masih ada penghapusan yang dapat diurungkan. Ukuran file dari perangkat dibatasi `10 MiB`. Membatalkan pemilih lokasi tidak mengubah transaksi. Ekspor ini tidak mengirim permintaan simpan, edit, atau hapus ke backend.

CSV hanya berisi pengeluaran bulan terpilih. Backup data server dijelaskan di bawah.

Implementasi CSV ditinjau melalui kode dan diff, tanpa tes, analyze, atau build baru.

## Backup Data Server

Backup dijalankan melalui CLI backend oleh pemilik database. Koneksi PostgreSQL dan kunci enkripsi tetap berada di lingkungan backend, tanpa menambah akses seluruh database pada aplikasi mobile.

Format data `1` mencakup seluruh baris aplikasi pada tabel `users`, `expenses`, `split_bills`, `split_bill_items`, dan `idempotency_requests`. Format data `2` menambah `personal_access`, termasuk identitas akses, hash PIN bila masih memakai alur lama, serta hash kode pemulihan. Akun juga mencakup hash password lama. Pembaca menerima kedua format; writer memakai format 1 bila tabel akses belum ada. Koneksi perangkat otomatis tetap memakai format yang sama. Token sesi/perangkat dan counter login tidak dicadangkan. Draft, koneksi lokal, dan vault PIN lama tetap berada pada perangkat.

Semua tabel dibaca dalam satu transaksi `REPEATABLE READ READ ONLY` agar salinan konsisten saat aplikasi sedang dipakai. Batasnya `100.000` baris per tabel dan `64 MiB` JSON sebelum kompresi. Pelampauan batas menghentikan pembuatan arsip; data tidak dipotong diam-diam.

Data dikompresi dengan gzip lalu dienkripsi memakai AES-256-GCM dari `node:crypto`, dengan nonce baru per arsip dan kunci acak 32 byte. Envelope enkripsi tetap versi 1 untuk kedua format data. File arsip berekstensi `.bonkuin-backup`. Kunci disimpan sebagai file `.bonkuin-key`; nilai kunci tidak dicetak. Direktori `.backups/`, arsip, dan file kunci diabaikan Git. Kode pemulihan plaintext tidak masuk arsip.

### Membuat Backup

Isi `DATABASE_URL_UNPOOLED` atau `DATABASE_URL` dalam `backend/.env.local`. URL direct diprioritaskan. Dari root repository:

```powershell
Set-Location backend
bun --env-file=.env.local run db:backup
```

Secara default, arsip baru dibuat di `.backups/` pada root repository dan kunci dibuat sekali pada `.backups/database.bonkuin-key`. Nama arsip berisi waktu UTC dan akhiran acak. File yang sudah ada tidak ditimpa. Output hanya menampilkan lokasi, versi, waktu, dan jumlah baris per tabel.

Lokasi dapat diatur dengan `--output` dan `--key`, atau `BACKUP_KEY_FILE` untuk kunci:

```powershell
bun --env-file=.env.local run db:backup --output ../.backups/salinan.bonkuin-backup --key ../.backups/database.bonkuin-key
```

Simpan salinan arsip di luar komputer ini dan simpan salinan kuncinya pada tempat aman yang terpisah. Jangan mengganti kunci lama bila masih membutuhkan arsip yang memakai kunci tersebut. Tanpa kunci yang sesuai, arsip tidak dapat dipulihkan.

### Membaca Informasi Arsip

```powershell
bun run db:backup-info --file ../.backups/NAMA-ARSIP.bonkuin-backup
```

Perintah ini membuka dan memvalidasi arsip lokal tanpa koneksi database. Tambahkan `--key PATH-KUNCI` jika kunci berada di lokasi lain. Isinya tidak dicetak; output hanya berisi versi, waktu, dan jumlah baris.

### Memulihkan ke Database Kosong

1. Siapkan database pemulihan terpisah. Terapkan skema Drizzle saat ini beserta tabel idempotensi, counter login, dan `personal_access`. Jangan jalankan seed atau aplikasi pada target sebelum pemulihan.
2. Isi `RESTORE_DATABASE_URL` dalam environment lokal dengan URL target. Biarkan URL sumber tetap tersedia agar pemeriksaan sumber/target dapat bekerja. Target yang sama dengan sumber yang dikonfigurasi ditolak, termasuk alias pooled/direct Neon.
3. Jalankan dari `backend/` dengan arsip dan kunci yang sesuai:

```powershell
bun --env-file=.env.local run db:restore-backup --file ../.backups/NAMA-ARSIP.bonkuin-backup
```

Pemulihan memvalidasi enkripsi, versi, dan tipe data sebelum menghubungi target. Tabel target dikunci dan seluruh delapan tabel aplikasi harus kosong. Data dimasukkan berurutan dalam satu transaksi, mempertahankan ID serta riwayat idempotensi. Posisi sequence asli ikut dicadangkan agar transaksi berikutnya tidak memakai ID yang pernah digunakan lalu dihapus. Tidak tersedia opsi menimpa atau menghapus data target.

Sesudah pemulihan, arahkan backend ke database yang dipulihkan dan hubungkan aplikasi kembali melalui [alur perangkat](./DEVICE_ACCESS.md). Format 2 memulihkan konfigurasi akses/kode sesuai snapshot. Format 1 tidak mempunyai metadata akses; siapkan aktivasi lewat `db:prepare-pin`. Jika kode snapshot tidak dimiliki, reset operasional dapat dilakukan secara sengaja pada target melalui panduan [reset akses](./PIN_ACCESS.md#bila-pin-dan-kode-sama-sama-hilang). Token sesi/perangkat lama tidak dipulihkan. Gunakan URL API pemulihan terpisah agar cache/draft perangkat produksi tetap terpisah.

### Pemakaian dan Status Verifikasi

Backup bersifat manual. Buat arsip sebelum migrasi/perubahan besar dan salin berkala ke media lain. Tidak ada penghapusan otomatis arsip lama atau penjadwalan baru.

Backup pertama format 1 berhasil dibuat pada `2026-12-23` dan dibuka kembali melalui `db:backup-info`: `1` akun, `5` pengeluaran, `1` split bill, `2` item, dan `0` request idempotensi. Nilai kredensial dan isi catatan tidak ditampilkan.

Pada `2026-12-26`, backup format 2 berhasil dibuat sebelum reset akses yang disetujui pengguna. Arsip berhasil dibuka memakai kunci lokal; isinya mencakup jumlah data yang sama seperti di atas serta `1` record `personal_access`. Setelah reset, seluruh isi tabel akun/transaksi dibandingkan dengan arsip dan tetap sama. Pemulihan ke database target belum dijalankan. Tes otomatis, analyze, dan build baru tidak dijalankan.

Format ini adalah backup data aplikasi pada skema Bonkuin saat ini. Pengaturan layanan Neon, role/izin PostgreSQL, objek database lain, environment deployment, kunci signing APK, dan data lokal perangkat tidak termasuk dalam arsip ini.
