# Bonkuin Stage 2 Backend Scaffolding Design Specification

> **Status:** Scaffolding selesai pada `8448d6c`, implementasi API MVP selesai pada `bc55563`. Deploy MVP sudah tercatat.
> **Cakupan dokumen:** Arsip desain scaffolding. Stub route telah diganti implementasi penuh. Skema tambahan, endpoint terbaru, dan penerapan yang belum dikonfirmasi dicatat dalam [STATUS.md](../../STATUS.md), diperbarui `2026-12-15`.
> **Target:** `backend/` (Next.js App Router API-only + Drizzle ORM + Neon PostgreSQL)
> **Sumber utama:** [prd.md](../../../prd.md)
> **Pendekatan dipilih:** Opsi A (Modular Service Boundary + Skema Drizzle & Stub Route)

## 1. Intent & Why

Setelah Tahap 1 client Flutter (`mobile/`) selesai dan di-commit di branch `main`, Tahap 2 membangun layanan REST API serverless untuk **Bonkuin** di folder `backend/` (Vercel *Root Directory*: `backend`).

Fase scaffolding ini menyiapkan fondasi proyek Next.js App Router (API-only, tanpa halaman UI web), skema database Drizzle ORM (`bonkuin` di Neon), modul pembatas layanan (`src/lib/`), kerangka 5 route `/api/*` (`health` + 4 kontrak PRD), konfigurasi Drizzle, dan pipeline typecheck/build/test memakai **Bun 1.4.5** di lokal sambil tetap 100% kompatibel dengan runtime Node.js serverless di Vercel.

## 2. Goals, Non-Goals, & Anti-Goals

### Goals
* Menyiapkan proyek Next.js App Router TypeScript (`strict: true`, path alias `@/* -> ./src/*`) khusus API-only tanpa halaman UI web.
* Mendefinisikan skema Drizzle lengkap untuk semua 5 tabel di `prd.md` §5 (`users`, `api_tokens`, `expenses`, `split_bills`, `split_bill_items`) dengan `bigserial({ mode: 'number' })`, `bigint({ mode: 'number' })`, foreign key `onDelete: 'cascade'`, serta composite index `(user_id, spent_at)`.
* Mengonfigurasi koneksi Neon sesuai praktik resmi serverless: `getHttpDb()` (`drizzle-orm/neon-http`) untuk query statis/one-shot dan `withTransactionDb()` (`Pool` `@neondatabase/serverless` + `drizzle-orm/neon-serverless` dengan `pool.end()` di `finally`) khusus transaksi interaktif, tanpa membocorkan pool singleton `globalThis` maupun gagal saat `next build`.
* Membentuk modul batas layanan di `src/lib/` (`http.ts`, `health.ts`, `validators.ts`, `auth.ts` contract stub, `split-calculator.ts` contract stub), kerangka `src/db/seed.ts`, `neon.ts` + `.env.example` (dan `.env.local` lewat `neon deploy`), serta stub 4 endpoint PRD + `/api/health` yang menguji koneksi Neon Postgres live.
* Memastikan `tsc --noEmit`, `bun test`, `next lint` / `eslint`, dan `next build` berjalan hijau sebelum logika endpoint penuh ditulis.

### Non-Goals (Ditangguhkan ke Fase Implementasi API Berikutnya)
* Implementasi penuh helper kripto (`auth.ts`), port penuh kalkulator pembulatan (`split-calculator.ts` + unit test paritas Dart), dan logika seed user (`seed.ts`).
* Implementasi query database dan transaksi untuk `POST /api/login`, `GET/POST /api/expenses`, `DELETE /api/expenses/[id]`, dan `POST /api/split-bills`.
* Eksekusi `drizzle-kit push` dan seed ke database Neon live (menunggu kredensial `.env` pengguna).
* Integrasi client Flutter ke API Vercel (Tahap 3).

### Anti-Goals
* Jangan membuat halaman web UI dashboard, komponen frontend, atau menginstal library UI/CSS seperti Tailwind yang tidak diperlukan API-only service.
* Jangan menginisialisasi koneksi DB secara eager di top-level import sehingga `next build` atau unit test murni gagal jika `DATABASE_URL` kosong.
* Jangan memakai runtime API khusus Bun (`Bun.*`) di dalam `backend/src/` agar kode produksi berjalan identik di Vercel Node.js serverless.

## 3. Constraints & Tooling Compatibility

* **Runtime Lokal vs Produksi:** Lokal memakai `bun 1.4.5` (`bun install`, `bun test`, `bunx --bun next dev`, `bunx drizzle-kit`); produksi Vercel memakai Node.js serverless (`crypto` built-in Node, `@neondatabase/serverless` `Pool` + `ws` fallback bila `globalThis.WebSocket` belum tersedia).
* **Next.js App Router Params:** Dynamic route `[id]/route.ts` menggunakan signature async `context: { params: Promise<{ id: string }> }`.
* **Environment Variables (`backend/.env.example`):**
  * `DATABASE_URL` (pooled `-pooler`, `sslmode=require`) untuk API runtime.
  * `DATABASE_URL_UNPOOLED` (direct tanpa `-pooler`, `sslmode=require`) untuk `drizzle-kit push` dan CLI seed.
* **Tipe Nominal & Tanggal:** Semua nominal Rupiah (`amount`, `delivery_fee`, `total_amount`, `price`) bertipe PostgreSQL `BIGINT` dengan `{ mode: 'number' }`; tanggal transaksi `spent_at` bertipe `date` string `'YYYY-MM-DD'`; persentase pajak `tax_percent` bertipe `numeric(5, 2)`.
* **Kerahasiaan:** `.env*` tetap diabaikan Git lewat root `.gitignore` dan `backend/.gitignore`; tidak ada kredensial nyata di kode sumber.

## 4. Approaches Considered & Selected

1. **Opsi A (Dipilih): Modular Service Boundary (`src/db/`, `src/lib/`, `src/app/api/`)**
   - Memisahkan koneksi & skema Drizzle, kontrak validasi `zod`, kontrak auth `scrypt`/SHA-256, kontrak kalkulator split bill, serta route handlers tipis.
   - *Kelebihan:* Memungkinkan TDD unit test `bun test` tanpa database live, menjaga paritas kontrak dengan Flutter sejak hari pertama, dan siap diisi di fase implementasi API berikutnya.
2. **Opsi B: Flat Route Handlers**
   - Query, validasi, dan kalkulasi ditulis langsung di 4 file `route.ts`; ditolak karena berisiko duplikasi Bearer auth dan sulit di-unit-test terpisah.
3. **Opsi C: Next.js + `schema.ts` Saja**
   - Tanpa modul `src/lib/` dan tanpa stub routes; ditolak karena kontrak antar-layer belum terkunci sebelum fase implementasi API.

## 5. Planned Architecture & File Map (`backend/`)

```text
backend/
  package.json
  tsconfig.json
  next.config.ts
  drizzle.config.ts
  eslint.config.mjs
  .env.example
  .gitignore
  src/
    app/
      api/
        health/route.ts          # GET -> 200 { ok: true, service: 'bonkuin-api' }
        login/route.ts           # POST -> uniform 501 NOT_IMPLEMENTED stub
        expenses/route.ts        # GET, POST -> uniform 501 NOT_IMPLEMENTED stub
        expenses/[id]/route.ts   # DELETE -> uniform 501 NOT_IMPLEMENTED stub (Promise params)
        split-bills/route.ts     # POST -> uniform 501 NOT_IMPLEMENTED stub
    db/
      index.ts                   # Lazy Neon Pool + Drizzle instance (ws fallback)
      schema.ts                  # 5 Drizzle pgTable definitions + expenses index
      seed.ts                    # CLI-safe seed skeleton (no DB work on import)
    lib/
      http.ts                    # jsonOk, jsonError, notImplemented, parseJsonBody
      validators.ts              # Zod schemas for all 4 PRD API contracts
      auth.ts                    # Typed interfaces & notImplemented stubs (implemented next phase)
      split-calculator.ts        # Typed parity interfaces & notImplemented stub (implemented next phase)
  test/
    health.test.ts               # Smoke test for /api/health & all 4 stub routes
    validators.test.ts           # Unit tests for zod schemas & http helpers
```

## 6. Schema, API Contracts, & Builder Calls

* **Drizzle Schema (`src/db/schema.ts`):**
  * `users`: `id` (`bigserial mode: 'number'`, PK), `name`, `email` (unique), `passwordHash` (`password_hash`), `createdAt`.
  * `apiTokens` (`api_tokens`): `id`, `userId` (`bigint mode: 'number'`, FK `users.id` cascade), `tokenHash` (`token_hash`, unique), `createdAt`, `expiresAt` (nullable).
  * `expenses`: `id`, `userId` (FK `users.id` cascade), `amount` (`bigint mode: 'number'`), `category` (`Makan | Ngopi | Transport | Lainnya`), `note` (nullable), `spentAt` (`date mode: 'string'`), `source` (`default 'manual'`), `createdAt` + composite index `expenses_user_spent_at_idx` on `(userId, spentAt)`.
  * `splitBills` (`split_bills`): `id`, `userId` (FK `users.id` cascade), `title`, `taxPercent` (`numeric(5, 2)` `default '0'`), `deliveryFee` (`bigint mode: 'number'` `default 0`), `totalAmount` (`bigint mode: 'number'`), `createdAt`.
  * `splitBillItems` (`split_bill_items`): `id`, `splitBillId` (FK `split_bills.id` cascade), `name`, `price` (`bigint mode: 'number'`), `participantsJson` (`jsonb.$type<string[]>()`), `createdAt`.
* **HTTP Error Envelope (`src/lib/http.ts`):** Respons JSON konsisten `{ "error": { "code": "...", "message": "..." } }` agar klien Flutter Tahap 3 dapat menampilkan pesan gangguan yang seragam.
* **Zod Contracts (`src/lib/validators.ts`):**
  * `loginSchema`: `email` (`email()` trim lowercase), `password` (`min(1)`).
  * `monthQuerySchema`: `month` (`^\d{4}-(0[1-9]|1[0-2])$`).
  * `createExpenseSchema`: `amount` (`int().positive()`), `category` (`Makan | Ngopi | Transport | Lainnya`), optional trimmed `note` (nullable/max 80), `spent_at` (valid calendar `YYYY-MM-DD`).
  * `expenseIdParamSchema`: positive integer ID string (`^[1-9]\d*$`) parsed to `number`.
  * `createSplitBillSchema` (diselaraskan dengan Flutter + PRD, disetujui pengguna):
    * `title`: opsional/boleh string kosong (dinormalisasi di endpoint menjadi `'Split Bill'` saat implementasi API).
    * `tax_percent`: number `0..100` finite (default `0`).
    * `delivery_fee`: integer `>= 0` (default `0`).
    * `my_name`: string non-empty setelah trim.
    * `save_my_share`: boolean (default `true`).
    * `spent_at`: opsional valid calendar `'YYYY-MM-DD'` (fallback ke tanggal zona `Asia/Jakarta` di server bila tidak dikirim).
    * `items`: array minimal 1 item; tiap item memiliki optional `id` (`string`), opsional/boleh kosong `name` (`string`, dinormalisasi server `'Item <N>'`), `price` (`int >= 0`), dan `participants` (`string[]`), dengan validasi tambahan: minimal 1 item berharga `> 0`, dan setiap item berharga `> 0` wajib punya minimal 1 peserta tidak kosong.
* **Calls & Decisions Locked In:**
  * Stubs `auth.ts`, `split-calculator.ts`, and `seed.ts` provide exact interfaces/types + throwing scaffold stubs in this scaffolding pass; full DB-free crypto/calculator implementations & parity tests belong cleanly to the Stage 2 API Implementation Plan.
  * All 4 PRD route stubs (`login`, `expenses`, `expenses/[id]`, `split-bills`) uniformly return `501 NOT_IMPLEMENTED` via `notImplemented()` without partial `400`/`401` gating until endpoint implementation.
  * Calendar date validation in `validators.ts` rejects impossible dates such as `2026-02-30` rather than relying purely on regex.
