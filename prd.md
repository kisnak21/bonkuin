# PRD: Bonkuin (Monorepo: Flutter + Next.js API + Drizzle + Neon)

## 1. Ringkasan Produk

**Bonkuin** (*Bonkuin — Catat Pengeluaran Harian & Split Bill*) adalah aplikasi mobile pribadi untuk mencatat pengeluaran harian dengan cepat dan menghitung *split bill* makan bareng teman (termasuk pajak dan ongkir proporsional), dilengkapi mikro-interaksi responsif yang tetap ringan dipakai setiap hari.

* **Struktur repo:** Monorepo `bonkuin/`
  * `prd.md` — dokumen acuan utama
  * `backend/` — Next.js App Router (API-only via `src/app/api/**`), deploy ke **Vercel** dengan *Root Directory* `backend`
  * `mobile/` — Flutter / Dart (package: `bonkuin`, Application ID: `com.kresna.bonkuin`)
* **Database:** PostgreSQL di **Neon** (nama database: `bonkuin`) dengan **Drizzle ORM**
* **Target MVP:** 4 layar utama, alur input kurang dari 5 detik, siap dipakai harian.

### Scope MVP

* **In scope:** Login berbasis Bearer token, catat pengeluaran dengan pilihan tanggal, edit pengeluaran, riwayat transaksi bulanan, hapus transaksi dengan gestur geser dan opsi urungkan, kalkulator *split bill* proporsional, simpan porsi pribadi dengan pilihan kategori, riwayat split bill, serta salin dan bagikan ringkasan per orang.
* **Out of scope:** Multi-mata uang, OCR struk otomatis, sinkronisasi rekening bank, upload foto struk, *dark/light theme switcher*, halaman web dashboard.

### Status Implementasi per 23 Desember 2026

MVP dan empat kelompok perbaikan sudah diimplementasikan sampai commit `da741d9`, meliputi idempotensi, tanggal/edit/urungkan hapus, cache/draft, serta riwayat/berbagi/kategori split bill. Pengguna melaporkan migrasi database dan pergantian password sudah selesai. Deploy backend terbaru dan build release mobile belum dikonfirmasi.

Pekerjaan sesi, rilis, dan UX yang belum selesai dicatat dalam [STATUS.md](./docs/STATUS.md). Perubahan terakhir cache/draft serta perbaikan riwayat belum diuji ulang karena pengguna menghentikan pengujian. Catatan verifikasi MVP tidak berlaku otomatis untuk implementasi terbaru.

Target saat ini adalah penggunaan pribadi. Sesi berbatas waktu, logout server, pembatas login, draft pengeluaran manual, dan konfigurasi signing sudah diimplementasikan. Langkah migrasi, rotasi password akun lama, dan signing lokal dijelaskan dalam [panduan rilis pribadi](./docs/PERSONAL_RELEASE.md). Perubahan ini belum dites, dibuild, atau dideploy.

## 2. Arsitektur & Konfigurasi Teknis

* **Mobile (`mobile/` — Flutter):**
  * Material 3 dimatikan untuk komponen default yang kaku; bangun widget kustom sendiri.
  * State management menggunakan `flutter_bloc` secara konsisten.
  * Animasi: prioritaskan animasi implisit bawaan (`AnimatedSwitcher`, `AnimatedContainer`, `TweenAnimationBuilder`) dan `AnimationController` ringan untuk gestur/transisi utama tanpa menambah package animasi berat.
  * Nominal uang: selalu `int` (Rupiah penuh, tanpa `double`).
* **Backend (`backend/` — Next.js App Router + Drizzle + Neon di Vercel):**
  * API-only menggunakan Route Handlers di `src/app/api/**/route.ts` tanpa halaman UI web.
  * Query satu kali menggunakan `@neondatabase/serverless` dan `drizzle-orm/neon-http`. Transaksi interaktif menggunakan `drizzle-orm/neon-serverless` dengan WebSocket `Pool` agar `db.transaction(...)` berjalan penuh.
  * Pisahkan dua environment variable di `.env` dan Vercel: `DATABASE_URL` (*pooled* `-pooler`, `sslmode=require`) untuk runtime API, dan `DATABASE_URL_UNPOOLED` (*direct* tanpa `-pooler`) untuk `drizzle-kit push` / migrasi.
  * Autentikasi untuk klien Flutter memakai Bearer token opaque: token acak 32 byte dikirim ke klien, sedangkan database (`api_tokens`) hanya menyimpan hash SHA-256-nya (`token_hash`). Password di-hash menggunakan `crypto.scrypt` (Node built-in) dengan salt per user dan dibandingkan memakai `crypto.timingSafeEqual`.
  * Nominal uang disimpan sebagai `bigint({ mode: 'number' })` di skema Drizzle (`BIGINT` di PostgreSQL).
  * Validasi request memakai `zod`. Semua endpoint selain `POST /api/login` dan `GET /api/health` wajib memverifikasi header `Authorization: Bearer <token>`.

## 3. Arah Desain UI & Motion

* **Layout:** Asimetris dan lega—hindari kartu simetris yang semuanya rata tengah. Total pengeluaran bulan ini diletakkan rata kiri dengan ukuran besar, lalu tombol aksi cepat (`+ Catat` dan `Split Bill`) disusun sejajar dengan lebar tidak sama di bawah/sampingnya.
* **Palet Warna:**
  * Background utama: `#F7FAFC`
  * Surface / kartu: `#FFFFFF` dengan border tipis `1px` `#E2E8F0` (tanpa shadow tebal)
  * Aksen utama: Biru muda `#38BDF8` (pressed `#0284C7`) — **jangan gunakan warna ungu**
  * Teks utama: `#0F172A`, teks sekunder: `#64748B`
  * Nominal keluar: `#EF4444`, lunas / positif: `#10B981`
* **Tipografi & Angka:** Aktifkan `FontFeature.tabularFigures()` pada semua tampilan nominal Rupiah agar angka tidak bergeser horizontal saat beranimasi.
* **Aturan Motion Harian:**
  * Durasi mikro-interaksi `150–260 ms` dengan kurva `Curves.easeOutCubic`; jangan pernah memblokir tap berikutnya saat animasi berjalan.
  * Angka total bulanan bertransisi halus setiap kali transaksi ditambah atau dihapus.
  * Chip kategori dan tombol aksi memberi skala tekan halus (`0.97`) + `HapticFeedback.lightImpact()`.
  * Pembukaan `AddExpenseSheet` dan `SplitBillScreen` menggunakan transisi container/sheet yang menyatu dari tombol pemicunya.
  * Baris transaksi mendukung geser kiri (`Dismissible`) untuk hapus dengan animasi tinggi menyusut rapi.

## 4. Spesifikasi Layar & User Flow

1. **Akses PIN (`AccessScreen`)**
   * Pemakaian pertama membuat PIN enam angka dan konfirmasi. Sesi lama yang valid menghubungkan data; instalasi bersih memakai kode aktivasi/pemulihan sekali.
   * Kode pemulihan terpisah ditampilkan dan harus dikonfirmasi sudah disimpan sebelum masuk Beranda. Pembukaan berikutnya memakai PIN; form email/password tidak digunakan pada alur produksi.
   * Vault per API disimpan terenkripsi di perangkat, sementara Bearer produksi berada dalam memori. Kunci saat aplikasi ditinggalkan dan tombol Kunci aplikasi mempertahankan state halaman di bawah overlay yang menutup seluruh Navigator.
   * Lima PIN salah memberi jeda persisten. Lupa PIN atau pindah HP memakai kode pemulihan, memutar identitas/kode, serta mencabut sesi lama tanpa mengubah ID akun/transaksi. Lihat [panduan PIN](./docs/PIN_ACCESS.md).
   * Sesudah akses pertama, satu layar panduan memperkenalkan Catat, Split Bill, serta riwayat/CSV. Buka Beranda atau Lewati panduan menandainya selesai per akun/API pada perangkat. Membuka PIN lagi tidak mengulang panduan.
2. **`HomeScreen`**
   * Header ringkasan total pengeluaran bulan berjalan (rata kiri, angka besar tabular) dengan pemilih bulan (`YYYY-MM`).
   * Dua tombol aksi cepat dengan lebar asimetris: `+ Catat` (lebih lebar, aksen `#38BDF8`) dan `Split Bill` (sekunder, border `#E2E8F0`).
   * Tautan `Riwayat split bill` membuka daftar tagihan tersimpan, terbaru lebih dulu. Daftar mendukung tarik untuk memperbarui, muat halaman berikutnya, serta coba lagi saat koneksi gagal.
   * `Ekspor CSV` menyalin daftar bulan yang sedang tampil ke file UTF-8 BOM dengan kolom ID, tanggal, kategori, catatan, nominal Rupiah, dan sumber. Panel menampilkan jumlah/total dan keterangan jika memakai data terakhir dari perangkat. Pengguna dapat menyimpan melalui pemilih lokasi atau membagikan file. Ekspor dinonaktifkan saat daftar kosong atau masih ada penghapusan yang dapat diurungkan.
   * Daftar transaksi terbaru yang dikelompokkan per tanggal (`spent_at`); ketuk transaksi untuk mengedit nominal, kategori, catatan, atau tanggal.
   * Geser kiri membuka dialog `Hapus transaksi?` dengan catatan/kategori, nominal, dan tanggal. `Batal`, tombol kembali, atau menutup dialog membatalkan tindakan. Setelah memilih `Hapus`, transaksi disembunyikan dan tersedia waktu 5 detik untuk `Urungkan` sebelum request dikirim. Jika data berubah saat dialog terbuka, konfirmasi dibatalkan. Retry hapus yang gagal melewati konfirmasi dan jeda Urungkan yang sama. Transaksi dikembalikan jika request gagal. Penghapusan tertunda diselesaikan saat aplikasi masuk latar belakang atau sebelum logout.
   * Cache bulanan tersimpan terenkripsi dan dipisahkan per akun serta lingkungan API. Saat pembaruan gagal, Beranda mempertahankan catatan dan total terakhir untuk bulan yang dipilih, menampilkan waktu pembaruan terakhir, dan menyediakan `Coba Lagi`.
3. **`AddExpenseSheet`**
   * Bottom sheet interaktif dengan input nominal besar menggunakan keypad angka kustom.
   * Chip kategori horizontal: `Makan`, `Ngopi`, `Transport`, `Lainnya`.
   * Field catatan opsional dan tombol `Simpan`.
   * Pemilih tanggal, dengan tanggal hari ini sebagai nilai awal. Saat dibuka dari transaksi, form terisi data lama dan menyimpan perubahan pada ID transaksi yang sama.
   * Draft pengeluaran baru memulihkan nominal, kategori, catatan, tanggal, dan key retry. Identitas request tersimpan sebelum pengiriman agar membuka ulang form dapat melanjutkan penyimpanan yang belum terkonfirmasi. Draft baru dipisahkan dari form edit.
4. **`SplitBillScreen`**
   * Judul tagihan (opsional), daftar nama teman (tandai satu orang sebagai porsi sendiri), daftar item (`nama`, `harga`, dan siapa saja yang ikut item tersebut).
   * Input `Pajak (%)` dan `Ongkir (Rp)`.
   * Perhitungan langsung di klien:
     * Subtotal tiap orang dihitung dari harga item dibagi rata ke peserta item tersebut.
     * Pajak dan ongkir dibagi proporsional sesuai rasio subtotal tiap orang terhadap total subtotal item.
     * Selisih pembulatan Rupiah (jika ada `1–2 Rp`) dialokasikan deterministik ke peserta dengan porsi terbesar (atau peserta pertama jika seri) sehingga jumlah total seluruh peserta **selalu sama persis** dengan grand total tagihan.
   * Tombol `Simpan Porsiku` mengirim payload ke backend dan otomatis mencatat porsi pengguna sebagai transaksi `expenses` dengan `source = 'split_bill'`.
   * Kategori porsi pribadi dapat dipilih dari `Makan`, `Ngopi`, `Transport`, dan `Lainnya`, dengan nilai awal `Makan`. Pilihan ikut tersimpan dalam draft.
   * Pembagian yang sudah lengkap dapat disalin atau dibagikan melalui menu berbagi perangkat. Ringkasan memuat judul, subtotal, pajak, ongkir, grand total, dan rincian tiap orang.
   * Draft tersimpan otomatis di perangkat dan dimuat kembali saat layar atau aplikasi dibuka ulang. Judul, peserta, item, pajak, ongkir, serta pilihan porsi pribadi dipertahankan. ID retry dan tanggal percobaan pertama ikut tersimpan agar melanjutkan request yang sempat timeout tetap memakai identitas yang sama.
   * Draft yang sudah dikonfirmasi tersimpan di server dibersihkan. Perubahan yang lebih baru tetap dipertahankan bila respons request sebelumnya datang terlambat.
5. **Riwayat dan Rincian Split Bill**
   * Hanya menampilkan tagihan milik pengguna yang sedang login. Ketuk tagihan untuk melihat item, peserta, serta rincian pembagian yang dapat disalin atau dibagikan kembali.
   * Total tersimpan menjadi acuan perhitungan ulang, termasuk untuk tagihan lama dengan persentase pajak yang telah dibulatkan di database. Data yang tidak lengkap menampilkan pesan gagal memuat rincian.
   * Riwayat tidak menandai porsi pribadi atau status pencatatan pengeluaran karena hubungan tersebut belum disimpan dalam skema tagihan.

## 5. Skema Database (PostgreSQL / Neon via Drizzle ORM)

* `users`:
  * `id` (`bigserial`, PK)
  * `name` (`text`, not null)
  * `email` (`text`, unique, not null)
  * `passwordHash` -> `password_hash` (`text`, not null, format `salt:hash` dari `scrypt`)
  * `createdAt` -> `created_at` (`timestamp`, defaultNow)
* `api_tokens`:
  * `id` (`bigserial`, PK)
  * `userId` -> `user_id` (`bigint`, FK -> `users.id`, `onDelete: 'cascade'`)
  * `tokenHash` -> `token_hash` (`text`, unique, not null, SHA-256 hex)
  * `createdAt` -> `created_at` (`timestamp`, defaultNow)
  * `expiresAt` -> `expires_at` (`timestamp`, nullable)
* `expenses`:
  * `id` (`bigserial`, PK)
  * `userId` -> `user_id` (`bigint`, FK -> `users.id`, `onDelete: 'cascade'`)
  * `amount` (`bigint` mode `number`, not null)
  * `category` (`text`: `Makan` | `Ngopi` | `Transport` | `Lainnya`)
  * `note` (`text`, nullable)
  * `spentAt` -> `spent_at` (`date`, composite index bersama `user_id`)
  * `source` (`text`: `manual` | `split_bill`, default `'manual'`)
  * `createdAt` -> `created_at` (`timestamp`, defaultNow)
* `split_bills`:
  * `id` (`bigserial`, PK)
  * `userId` -> `user_id` (`bigint`, FK -> `users.id`, `onDelete: 'cascade'`)
  * `title` (`text`, not null)
  * `taxPercent` -> `tax_percent` (`numeric(5, 2)`, default `'0'`)
  * `deliveryFee` -> `delivery_fee` (`bigint` mode `number`, default `0`)
  * `totalAmount` -> `total_amount` (`bigint` mode `number`, not null)
  * `createdAt` -> `created_at` (`timestamp`, defaultNow)
* `split_bill_items`:
  * `id` (`bigserial`, PK)
  * `splitBillId` -> `split_bill_id` (`bigint`, FK -> `split_bills.id`, `onDelete: 'cascade'`)
  * `name` (`text`, not null)
  * `price` (`bigint` mode `number`, not null)
  * `participantsJson` -> `participants_json` (`jsonb`, array string nama peserta)
  * `createdAt` -> `created_at` (`timestamp`, defaultNow)

* `idempotency_requests`:
  * Primary key gabungan `user_id`, `operation`, dan `key`, sehingga identitas request dipisahkan menurut pengguna dan operasi.
  * `userId` -> `user_id` (`bigint`, FK -> `users.id`, `onDelete: 'cascade'`)
  * `operation` dan `key` (`text`, not null)
  * `requestHash` -> `request_hash` (`text`, not null)
  * `responseBody` -> `response_body` (`jsonb`, respons simpan yang dikonfirmasi)
  * `createdAt` -> `created_at` (`timestamp`, defaultNow)
  * Penambahan pada database MVP tersedia dalam [001_idempotency_requests.sql](./backend/sql/001_idempotency_requests.sql). Penerapan produksi belum dikonfirmasi.

* `login_rate_limits`:
  * `key` (`text`, primary key), identitas bucket email atau IP yang telah di-hash.
  * `attempts` (`integer`, not null)
  * `resetsAt` -> `resets_at` (`timestamptz`, not null, indexed)
  * Migrasi tersedia dalam [002_login_rate_limits.sql](./backend/sql/002_login_rate_limits.sql).

* `personal_access`: `user_id` PK/FK akun lama, `access_id` unik acak, `pin_hash` nullable sampai aktivasi, `recovery_hash` unik, `created_at`, `updated_at`. Migrasi: [003_personal_access.sql](./backend/sql/003_personal_access.sql). Hash kode dicadangkan; kode pemulihan plaintext tidak disimpan di server.

## 6. Kontrak REST API (`backend/src/app/api/**`)

Endpoint berikut sudah diimplementasikan di repository. Status deploy dan verifikasinya mengikuti [STATUS.md](./docs/STATUS.md).

Respons JSON memakai `Cache-Control: no-store`. Batas JSON adalah `4 MiB`, dengan batas login `4 KiB`; pelanggaran menerima `413 PAYLOAD_TOO_LARGE`.

`POST /api/expenses` dan `POST /api/split-bills` mendukung header opsional `Idempotency-Key` berupa `1..128` karakter `A-Z`, `a-z`, angka, titik, garis bawah, titik dua, atau tanda hubung. Key yang sama dengan payload tervalidasi yang sama mengembalikan respons simpan terdahulu dengan status `201`. Payload berbeda menerima `409 IDEMPOTENCY_CONFLICT`, sedangkan key tidak valid menerima `400 INVALID_IDEMPOTENCY_KEY`. Klien lama tanpa header tetap didukung.

* `GET /api/health`
  * Endpoint publik untuk status layanan dan koneksi database.

* `POST /api/login` (`src/app/api/login/route.ts`)
  * Endpoint kompatibilitas lama; setelah PIN aktif, login password ditolak dengan `403 PIN_LOGIN_REQUIRED`. Penerbitan token memakai lock akun yang sama dengan setup/pemulihan PIN.
  * Request: `{ "email": "...", "password": "..." }`
  * Response `200`: `{ "token": "...", "expires_at": "...", "user": { "id": 1, "name": "...", "email": "..." } }`
  * Token berlaku `30` hari secara default, diatur melalui `SESSION_TTL_DAYS` (`1..90`). Token lama tanpa expiry mengikuti batas tersebut sejak pembuatannya.
  * Login dibatasi menjadi `10` percobaan per email dan `30` per IP dalam jendela `15` menit. Respons `429 LOGIN_RATE_LIMITED` menyertakan `Retry-After`. Di luar Vercel, bucket IP bersama digunakan sampai ada integrasi proxy tepercaya.
* `POST /api/access/setup`
  * Request: `{ "access_id": "<32 hex>", "pin": "<6 angka>", "recovery_code": "<kode baru>", "previous_recovery_code": "<opsional>" }`, maksimal `4 KiB` dan tidak menerima field lain.
  * Setup pertama memerlukan Bearer lama yang valid, atau kode aktivasi/pemulihan pada `previous_recovery_code`. Tidak ada klaim akun anonim. Response `200`: `{ "token": "...", "expires_at": "...", "user": {...} }`.
  * Identitas dan kode baru yang sama mendukung retry setelah respons hilang. Perubahan akses dan pencabutan sesi lama berada dalam satu transaksi dengan lock akun.
  * Rate limit `10` percobaan per identitas dan `30` per IP dalam `15` menit. `429 ACCESS_RATE_LIMITED` memakai `Retry-After`.
* `POST /api/access/unlock`
  * Request: `{ "access_id": "<32 hex>", "pin": "<6 angka>" }`, maksimal `4 KiB`. Menerbitkan sesi dengan kebijakan TTL yang sama setelah validasi PIN; tidak memerlukan email/password.
  * Rate limit `30` percobaan per identitas dan `120` per IP dalam `15` menit. Kredensial tidak valid menerima `401 ACCESS_INVALID`; pesan tidak menyebut identitas akun.
* `POST /api/logout`
  * Menerima Bearer token dan menghapus token tersebut. Respons `204` juga berlaku untuk token yang sudah kedaluwarsa atau dicabut. Header Bearer yang tidak tersedia/tidak valid menerima `401`.
* `GET /api/expenses?month=YYYY-MM` (`src/app/api/expenses/route.ts`)
  * Response `200`: `{ "month": "2026-12", "month_total": 1250000, "items": [...] }`
* `POST /api/expenses` (`src/app/api/expenses/route.ts`)
  * Request: `{ "amount": 25000, "category": "Ngopi", "note": "Kopi susu", "spent_at": "2026-12-13" }`
  * Response `201`: objek expense baru
* `DELETE /api/expenses/[id]` (`src/app/api/expenses/[id]/route.ts`)
  * Response `204` (hanya boleh menghapus milik user yang sedang login; `404` jika bukan miliknya)
* `PATCH /api/expenses/[id]` (`src/app/api/expenses/[id]/route.ts`)
  * Request menerima minimal satu field `amount`, `category`, `note`, atau `spent_at`, dengan validasi yang sama seperti membuat pengeluaran. `note: null` atau string kosong menghapus catatan.
  * Response `200` berisi objek expense yang diperbarui. ID, `source`, dan waktu pembuatan dipertahankan. Field yang tidak dikirim tetap memakai nilai lama.
  * Wajib Bearer token dan kepemilikan `user_id`. Respons `404` untuk ID yang hilang atau milik pengguna lain, serta `400` untuk payload kosong, tanggal tidak valid, atau field yang tidak didukung.
* `POST /api/split-bills` (`src/app/api/split-bills/route.ts`)
  * Request: `{ "title": "Makan siang", "tax_percent": 10, "delivery_fee": 12000, "my_name": "Aku", "save_my_share": true, "items": [{ "name": "Ayam bakar", "price": 30000, "participants": ["Aku", "Budi"] }] }`
  * Response `201`: `{ "split_bill": {...}, "per_person": [{ "name": "Aku", "subtotal": 15000, "tax_share": 1500, "delivery_share": 6000, "total": 22500 }], "saved_expense": {...} }`
  * Wajib dibungkus `db.transaction(...)` (via `Pool` `@neondatabase/serverless`) agar penyimpanan `split_bills`, `split_bill_items`, dan `expenses` atomik.
  * Field opsional `category` menentukan kategori pengeluaran porsi pribadi, dengan nilai awal `Makan`. Retry dari klien atau draft lama tetap memakai hash idempotensi yang sama untuk kategori awal.
* `GET /api/split-bills?limit=20&before_id=<id>`
  * Wajib Bearer token. Daftar hanya milik pengguna yang login, diurutkan berdasarkan ID menurun. `limit` menerima angka `1..50` dan `before_id` opsional berupa ID positif.
  * Response `200`: `{ "items": [{ "id": 1, "title": "Makan siang", "tax_percent": 10, "delivery_fee": 12000, "total_amount": 45000, "created_at": "..." }], "next_before_id": null }`. Kirim kursor `next_before_id` untuk halaman berikutnya.
* `GET /api/split-bills/[id]`
  * Wajib Bearer token dan kepemilikan tagihan. Response `200` berisi `split_bill`, `items` dengan peserta, dan `per_person`. `saved_expense` bernilai `null` karena riwayat tidak menyimpan relasi ke pengeluaran.
  * `404` untuk ID yang hilang atau milik pengguna lain, `400` untuk ID tidak valid, serta `422 DETAIL_UNAVAILABLE` jika rincian lama tidak dapat direkonstruksi sesuai total tersimpan.

## 7. Backup dan Pemulihan Data

Backup data server tersedia melalui CLI `db:backup`, `db:backup-info`, dan `db:restore-backup`. Snapshot akun, pengeluaran, split bill, item, serta riwayat idempotensi diambil dalam transaksi read-only yang konsisten, dikompresi dan dienkripsi dengan kunci lokal terpisah. Format data `2` menambah metadata `personal_access`; pembaca tetap menerima format `1`. Pemulihan mempertahankan ID dan sequence, hanya menerima target berbeda dengan seluruh tabel aplikasi kosong, dan tidak memulihkan token sesi. Rincian format dan operasi terdapat pada [panduan ekspor dan backup](./docs/EXPORT_AND_BACKUP.md). Backup nyata format 1 sudah dibuat dan dibaca kembali; format 2 serta pemulihan ke target belum dijalankan.

## 8. Kriteria Penerimaan & Aturan Kerja AI Agent

1. Kerjakan bertahap:
   * Tahap 1 (`mobile/`): Buat `lib/theme/app_tokens.dart`, `lib/utils/split_calculator.dart` (beserta unit test pembagian & pembulatan Rupiah), dan 4 layar Flutter dengan data dummy sampai animasi terasa halus.
   * Tahap 2 (`backend/`): Siapkan proyek Next.js App Router, skema Drizzle ORM, script seed user awal, dan 4 file Route Handler terhadap database PostgreSQL Neon (`bonkuin`), lalu deploy ke Vercel dengan *Root Directory* `backend`.
   * Tahap 3 (`mobile/`): Hubungkan klien Flutter ke URL Vercel termasuk penanganan *cold-start* Neon/serverless (timeout wajar & tombol retry yang jelas saat koneksi pertama bangun).
2. Semua warna, spacing, radius, dan durasi animasi wajib berasal dari `mobile/lib/theme/app_tokens.dart`.
3. Pecah widget Flutter menjadi komponen kecil (maksimal ~150 baris per file) agar struktur kode mudah diaudit.
