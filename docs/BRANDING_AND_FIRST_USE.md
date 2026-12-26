# Identitas aplikasi dan panduan pertama

Diperbarui pada `2026-12-26`. Pengguna memilih panduan satu layar yang bisa dilewati. Identitas aplikasi tetap sama; sumber terbaru membuka panduan setelah [koneksi perangkat otomatis](./DEVICE_ACCESS.md), menggantikan gate PIN pada alur produksi. Artifact `1.0.0+2` masih memakai alur sebelumnya.

## Ikon dan nama

Nama tampilan Android, iOS, dan web adalah `Bonkuin`. Ikon memakai simbol struk yang sudah digunakan oleh `SketchReceiptMark`, dengan latar biru, kertas putih, dan garis tinta gelap. Identitas package/bundle dan konfigurasi signing tetap mengikuti aplikasi yang sudah ada.

- Sumber simbol: [bonkuin-mark.svg](../mobile/assets/branding/bonkuin-mark.svg).
- Komposisi ikon: [bonkuin-icon.svg](../mobile/assets/branding/bonkuin-icon.svg) dan [PNG 1024px](../mobile/assets/branding/bonkuin-icon-1024.png).
- Android menyediakan bitmap launcher lima density, adaptive foreground/background sejak API 26, serta lapisan monochrome sejak API 33.
- iOS memakai semua ukuran pada AppIcon asset catalog yang sudah ada, tanpa alpha channel.
- Web memperbarui favicon, ikon biasa/maskable, nama, deskripsi, dan warna manifest.

Pemisahan lapisan serta ruang aman Android mengikuti [panduan adaptive icons](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive). Varian maskable web mempertahankan simbol di area aman pada [spesifikasi Web App Manifest](https://www.w3.org/TR/appmanifest/#icon-masks).

Untuk mengekspor ulang dari root repository setelah dependency backend terpasang:

```powershell
bun scripts/generate-app-icons.mjs
```

Script memakai Sharp yang sudah terpasang bersama dependency Next.js backend, tanpa menambah dependency mobile. SVG menjadi sumber untuk bitmap dan vector drawable native.

Ikon dan label native masuk ke paket aplikasi. Untuk melihatnya pada emulator/perangkat, hentikan sesi `flutter run` lama lalu jalankan kembali agar resource native diperbarui. Pasang sebagai pembaruan dengan package ID dan signing key yang sama untuk mempertahankan data lokal, termasuk vault PIN.

## Panduan satu layar

Setelah koneksi perangkat berhasil dan kode pemulihan dikonfirmasi, panduan memperkenalkan:

1. `+ Catat` untuk nominal, kategori, dan tanggal pengeluaran.
2. `Split Bill` untuk membagi tagihan dan mencatat porsi pribadi.
3. Navigasi bulan, riwayat split bill, dan ekspor CSV di Beranda.

`Buka Beranda` dan `Lewati panduan` sama-sama menandai panduan selesai. Status disimpan lokal per akun dan URL API melalui `UserDataStorage`; membuka aplikasi kembali tidak menampilkannya ulang. Instalasi baru tanpa data lokal akan menampilkan panduan lagi. Jika penyimpanan marker gagal, pengguna tetap dapat melanjutkan pada sesi tersebut, tetapi panduan mungkin kembali pada pembukaan berikutnya.

Panduan berada setelah `DeviceAccessGate` dan tidak mengunci aplikasi ketika ditinggalkan. Navigator dan state Beranda dipertahankan di bawah panduan. Konten dapat digulir pada layar kecil, sedangkan tombol lanjut/lewati tetap berada di bawah. Beranda menampilkan `Welcome!` beserta pengingat mencatat pengeluaran, tanpa layar sambutan harian tambahan.

## Status pemeriksaan

Asset ikon berhasil diekspor dan PNG utama dilihat secara visual. Kode panduan, resource native, serta diff ditinjau; Dart diformat. Setelah itu, pengguna meminta build release: APK `1.0.0+2` berhasil dibuat dan signature/metadata diverifikasi. Tes, analyze, pemasangan APK, dan runtime panduan belum dijalankan. Detail artifact ada pada [catatan APK release](./ANDROID_RELEASE_1.0.0.md). Deploy backend terbaru dilaporkan selesai oleh pengguna; versi live tidak diperiksa ulang oleh agent.
