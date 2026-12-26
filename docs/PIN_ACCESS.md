# PIN dan pemulihan akses Bonkuin

Arsip alur PIN untuk APK `1.0.0+2`. Sumber produksi beralih ke [koneksi perangkat otomatis](./DEVICE_ACCESS.md) pada `2026-12-26` sesuai pilihan pengguna. CLI reset operasional di bawah tetap berlaku untuk kode aktivasi/pemulihan pada kedua alur; APK koneksi otomatis belum dibuild dan backend barunya belum dideploy.

Status per `2026-12-26`. Alur produksi mobile memakai PIN enam angka buatan pengguna. APK release `1.0.0+2` sudah berhasil dibuild dan signature/metadata diperiksa atas arahan pengguna. Pengguna kemudian melaporkan kegagalan akses pada APK yang dipasang di HP; perbaikan penanganan aktivasi tersedia di kode sumber, belum dibuild ke APK baru atau diperiksa runtime. Tes otomatis dan analyze tidak dijalankan. Detail artifact ada pada [catatan APK release](./ANDROID_RELEASE_1.0.0.md).

## Temuan akses di HP, 26 Desember 2026

Pengguna melaporkan pesan `Akses tidak valid. Gunakan kode pemulihan bila perlu.` saat membuka PIN dan ketika mencoba kode dari file aktivasi lama di `.backups`. Pemeriksaan baca-saja memastikan hash kode file tersebut sudah berbeda dari kode aktif di database yang dikonfigurasi lokal. Setup yang berhasil memang memutar kode, sehingga kode aktivasi lama tidak dapat dipakai kembali untuk memasang APK di HP lain. Gunakan kode terbaru yang ditampilkan aplikasi setelah setup atau pemulihan terakhir.

Health check API produksi merespons `200`; route setup dan unlock tersedia. Pemeriksaan ini tidak membuktikan akses pengguna berhasil atau memastikan seluruh konfigurasi database deploy sama dengan konfigurasi lokal.

Peninjauan kode menemukan bahwa penolakan pasti pada aktivasi pertama meninggalkan vault percobaan ketika belum ada vault sebelumnya. Layar kemudian meminta PIN walaupun aktivasi belum berhasil. Perbaikannya menghapus hanya vault percobaan pertama yang pasti ditolak, mengembalikan form setup, serta memulihkan vault lama bila yang gagal adalah pemulihan. Respons yang hilang atau percobaan sebelumnya yang hasilnya belum pasti tetap mempertahankan vault untuk retry. Pesan aktivasi yang ditolak dibedakan dari ketidakcocokan akses server setelah PIN lokal berhasil dibuka.

Atas persetujuan eksplisit pengguna, backup terenkripsi format 2 dibuat sebelum reset operasional `db:prepare-pin --reset` pada `2026-12-26`. Kode aktivasi baru ditulis ke file privat `.backups/*.bonkuin-recovery`, hash-nya dicocokkan dengan database, PIN server dikosongkan, dan jumlah sesi tersisa dikonfirmasi `0`. Perbandingan isi seluruh tabel akun/transaksi dengan arsip sebelum reset menyatakan data tetap sama: `1` akun, `5` pengeluaran, `1` split bill, `2` item, serta `0` request idempotensi. Nilai PIN, kode, dan hash tidak dicetak.

Gunakan kode baru lewat `Lupa PIN / Ganti HP` pada APK yang sudah terpasang, lalu buat PIN dan simpan kode pemulihan terbaru yang ditampilkan aplikasi. Aktivasi/pemulihan pada HP belum berhasil dikonfirmasi. Perbaikan penanganan aktivasi di sumber belum masuk APK `1.0.0+2` yang sudah dibagikan; build baru belum dijalankan.

## Alur sehari-hari

1. Saat pertama memakai versi PIN, buat enam angka dan ulangi untuk konfirmasi.
2. Simpan kode pemulihan yang ditampilkan, lalu centang konfirmasi penyimpanan sebelum masuk Beranda. Kode ini terpisah dari PIN dan dibuat acak oleh aplikasi.
3. Pada pembukaan berikutnya, masukkan PIN. Aplikasi juga terkunci saat masuk latar belakang dan menyediakan tombol `Kunci aplikasi` di Beranda.
4. `Lupa PIN / Ganti HP` menerima kode aktivasi/pemulihan dan PIN baru. Pemulihan mempertahankan akun serta transaksi lama, memutar kode pemulihan, dan mencabut seluruh sesi server sebelumnya.

Tampilan pribadi dan route yang sedang terbuka dipertahankan di bawah overlay kunci. Tombol kembali, fokus, pointer, serta semantics tidak membuka route pribadi saat terkunci. Lima PIN salah memberi jeda awal `30` detik, kemudian `60`, `300`, dan maksimal `900` detik pada blok berikutnya. Counter tersimpan di perangkat.

PIN membuka vault lokal dan dipakai untuk memperbarui sesi melalui HTTPS. Bila koneksi benar-benar tidak tersedia, vault yang sudah memiliki sesi dapat membuka cache. Respons penolakan dari server, respons tidak valid, dan kegagalan penyimpanan lokal tidak dianggap mode offline. Simpan/edit transaksi tetap membutuhkan server sebagaimana sebelumnya.

## Hubungan dengan data lama

ID akun serta seluruh transaksi tetap sama. Identitas akses acak disimpan di vault perangkat; pengguna tidak memasukkan email/password dalam alur mobile produksi. Token lama yang masih valid dapat mengizinkan setup PIN pertama tanpa kode aktivasi. Token lama dibersihkan setelah akses baru tersimpan, dan login password server ditolak setelah PIN aktif.

Instalasi bersih tidak mempunyai sesi lama, sehingga membutuhkan kode aktivasi/pemulihan sekali untuk menghubungkan akun yang benar. Tidak ada endpoint publik yang membolehkan instalasi sembarang mengklaim data pemilik database. Kode ini disiapkan oleh pemilik melalui CLI di bawah.

## Penerapan

1. Buat backup data server terlebih dahulu. Writer backup masih mendukung database sebelum migrasi PIN.
2. Terapkan [003_personal_access.sql](../backend/sql/003_personal_access.sql), setelah migrasi idempotensi dan pembatas login sebelumnya. Migrasi ini menambah tabel; tidak mengubah ID atau menghapus transaksi.
3. Deploy backend dengan `/api/access/setup` dan `/api/access/unlock` sebelum memakai mobile baru.
4. Jika perangkat tidak memiliki sesi lama, siapkan kode aktivasi dari `backend/`:

```powershell
bun --env-file=.env.local run db:prepare-pin
```

CLI memakai `SEED_USER_EMAIL` untuk memilih akun lama. `--email EMAIL` dapat dipakai secara eksplisit. Kode ditulis ke file privat `.backups/*.bonkuin-recovery`; terminal hanya mencetak lokasinya. Buka file secara lokal dan masukkan kode itu pada form setup mobile. CLI tidak membuat akun baru, tidak memasukkan password ke APK, dan menolak mengganti akses yang sudah disiapkan secara default.

Jika file kandidat kode tertinggal akibat koneksi putus, jangan menghapusnya: commit database mungkin sudah selesai. Output CLI membedakan akses yang sudah ada dengan hasil yang belum dapat dipastikan.

5. Perbarui dependency mobile lalu jalankan versi aplikasi yang baru. Build dan pengoperasian langkah tersebut dilakukan terpisah dari perubahan kode ini. Ikuti panduan signing jika mengganti APK debug dengan release.

## Bila PIN dan kode sama-sama hilang

Pemilik database dapat melakukan reset operasional yang disengaja:

```powershell
bun --env-file=.env.local run db:prepare-pin --reset
```

Reset memutar kode aktivasi, mengosongkan konfigurasi PIN lama, dan mencabut semua sesi dalam transaksi yang sama. Transaksi keuangan tidak dihapus. Gunakan kode baru melalui `Lupa PIN / Ganti HP`, lalu buat PIN dan simpan kode pemulihan baru yang ditampilkan aplikasi. Rotasi password lama melalui `db:rotate-password` tidak mengganti PIN.

## Penyimpanan dan retry

Vault per URL API disimpan melalui `FlutterSecureStorage`. Payload memakai AES-256-GCM dan kunci PBKDF2-HMAC-SHA256 melalui paket [cryptography](https://pub.dev/packages/cryptography), dengan salt acak, nonce baru setiap penulisan, parameter versi tetap, serta tanpa PIN mentah tersimpan. Sesi untuk request produksi berada dalam memori.

Identitas setup dan kode baru disimpan sebelum request dikirim. Bila jawaban server hilang, buka lagi menggunakan PIN baru yang sama; request yang sama dapat dilanjutkan tanpa memutar kode lagi. Kegagalan lokal setelah respons server tetap mempertahankan record provisioning. Jangan hapus data aplikasi ketika status setup/pemulihan belum pasti.

Kode pemulihan hanya ditampilkan setelah vault baru tersimpan dan memerlukan konfirmasi penyimpanan. Aplikasi dapat menyalinnya ke clipboard atas tindakan pengguna. Arsip server tidak berisi kode pemulihan plaintext atau vault perangkat.

## Backup

Backup data format `2` menyertakan `personal_access`: identitas akses, hash PIN, serta hash kode pemulihan. Pembaca tetap menerima arsip format `1`; envelope terenkripsi tetap versi `1`. Writer memakai format `1` pada database yang belum mempunyai tabel PIN.

Pemulihan arsip lama tanpa metadata PIN memerlukan `db:prepare-pin` pada database hasil pemulihan. Untuk format `2`, PIN server dan kode pemulihan mengikuti keadaan snapshot. Jika kode snapshot sudah tidak dimiliki, gunakan reset operasional pada database hasil pemulihan. Rincian backup dan syarat target kosong ada dalam [panduan backup](./EXPORT_AND_BACKUP.md).
