# Ekspor dan Backup Data

## Ekspor CSV Bulanan

Di Beranda, pilih bulan lalu tekan `Ekspor CSV`. Panel menampilkan jumlah transaksi dan total yang akan diekspor. Pilih `Simpan file` untuk menentukan lokasi melalui pemilih file perangkat, atau `Bagikan` untuk memakai aplikasi lain.

Nama file awal adalah `bonkuin-pengeluaran-YYYY-MM.csv`. Kolomnya adalah `id`, `tanggal`, `kategori`, `catatan`, `nominal_rupiah`, dan `sumber`. Tanggal memakai `YYYY-MM-DD`, nominal berupa Rupiah bulat tanpa pemisah ribuan, dan sumber memakai `manual` atau `split_bill`. Baris diurutkan berdasarkan tanggal lalu ID menaik.

CSV memakai delimiter koma, akhir baris CRLF, dan UTF-8 dengan BOM. Tanda kutip digandakan dan setiap sel dibungkus tanda kutip, termasuk catatan dengan koma atau baris baru. Catatan yang berpotensi menjadi rumus spreadsheet diberi awalan apostrof pada hasil ekspor.

Ekspor mengambil salinan daftar yang sedang tampil saat panel dibuka. Data terakhir di perangkat tetap dapat diekspor ketika offline, disertai keterangan pada panel jika data belum mutakhir atau sedang diperbarui. Perubahan daftar sesudah panel terbuka tidak mengubah file yang sedang diekspor.

Ekspor tidak tersedia saat daftar kosong atau masih ada penghapusan yang dapat diurungkan. Ukuran file dari perangkat dibatasi `10 MiB`. Membatalkan pemilih lokasi tidak mengubah transaksi. Ekspor ini tidak mengirim permintaan simpan, edit, atau hapus ke backend.

CSV hanya berisi pengeluaran bulan terpilih. Format backup dan prosedur pemulihan database disiapkan terpisah.

Implementasi CSV ditinjau melalui kode dan diff, tanpa tes, analyze, atau build baru.
