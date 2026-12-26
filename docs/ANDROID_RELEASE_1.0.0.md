# APK pribadi Bonkuin 1.0.0+2

Dibuild pada `2026-12-25`, atas arahan pengguna untuk menyiapkan APK release. Build selesai dalam sekitar `125` detik. Tes otomatis dan `flutter analyze` tidak dijalankan.

## Artifact

| Properti | Nilai |
| --- | --- |
| Nama tampilan | Bonkuin |
| Versi | `1.0.0` |
| Version code | `2` |
| Package ID | `com.kresna.bonkuin` |
| API | `https://bonkuin.vercel.app` |
| Arsitektur | `arm64-v8a`, `armeabi-v7a`, `x86_64` |
| Target SDK | `36` |
| Ukuran | `55.257.265` byte, sekitar `52,7 MiB` |
| Output Flutter | `mobile/build/app/outputs/flutter-apk/app-release.apk` |
| Salinan bernama | `.backups/releases/Bonkuin-1.0.0+2.apk` |
| Metadata lokal | `.backups/releases/Bonkuin-1.0.0+2.apk.json` |

Artifact dan metadata lokal diabaikan Git. Paket mencakup PIN/pemulihan, ikon Bonkuin, dan panduan satu layar. Sumber build adalah checkout `1040855` beserta perubahan lokal yang sudah ada pada `mobile/lib/data/storage/pin_vault.dart` dan `mobile/pubspec.lock`; kedua perubahan pengguna itu tetap dipertahankan tanpa dimasukkan ke commit dokumentasi rilis.

Perintah yang dijalankan dari `mobile/`, setelah environment Windows tersimpan dimuat ulang:

```powershell
flutter build apk --release --no-pub --dart-define=BONKUIN_API_URL=https://bonkuin.vercel.app
```

`--no-pub` memakai dependency yang sudah tersedia dan mempertahankan lockfile saat build.

## Pemeriksaan artifact

`apksigner verify --verbose --print-certs` menerima signature APK. Fingerprint sertifikat APK cocok dengan sertifikat pada keystore release yang dikonfigurasi. Password signing dibaca oleh tooling tanpa dicetak. `aapt2 dump badging` mengonfirmasi package ID, nama/versi, target SDK, arsitektur, dan paket tanpa flag debuggable.

SHA-256 APK:

```text
40fd401b4d6d6f1336496dbc9059abb0dc225e5f56c1bf7b0e864a62b72be1cb
```

SHA-256 sertifikat signing publik:

```text
b114e872312dc1a977273c3032d1bfa221c26a51da4661933047c17269da92d8
```

Salinan bernama memiliki checksum yang sama dengan output Flutter.

## Batas pemeriksaan dan pemasangan

Pada `2026-12-26`, pengguna melaporkan APK sudah dipasang di HP, tetapi akses PIN gagal dan percobaan pemulihan memakai file aktivasi lama ditolak. Reset akses kemudian diizinkan dan kode baru diterbitkan setelah backup; data akun/transaksi tetap sama. Sumber selanjutnya beralih ke [koneksi perangkat otomatis](./DEVICE_ACCESS.md) sesuai pilihan pengguna. Artifact `1.0.0+2` di atas tetap memakai PIN dan belum memuat perbaikan aktivasi atau alur tanpa login harian. Deploy backend perangkat, build APK pengganti, dan runtime HP belum dilakukan.

APK release memakai signing key pribadi. Jika perangkat sebelumnya berisi APK debug dengan package ID yang sama, Android tidak dapat memperbaruinya memakai sertifikat release yang berbeda. Sebelum migrasi instalasi, simpan draft penting ke server dan simpan **kode pemulihan terbaru dari aplikasi**. Kode aktivasi awal yang sudah dipakai telah digantikan oleh kode pemulihan tersebut. Penghapusan aplikasi lama tidak dilakukan dalam pekerjaan build ini.

Simpan keystore dan `key.properties` di tempat aman terpisah dari APK yang dibagikan. Kunci yang sama diperlukan untuk pembaruan berikutnya. Langkah signing umum ada pada [panduan rilis pribadi](./PERSONAL_RELEASE.md).
