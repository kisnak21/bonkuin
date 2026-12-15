# Bonkuin Stage 2 Backend Scaffolding Implementation Plan

> **Status per 2026-12-15:** Rencana scaffolding telah diselesaikan pada `8448d6c`. Stub route dilanjutkan menjadi API MVP pada `bc55563`, dengan deploy MVP sudah tercatat.
> **Cakupan checklist:** Catatan pengerjaan dan verifikasi scaffolding. Skema idempotensi, endpoint baru, dan deploy yang belum dikonfirmasi mengikuti [STATUS.md](../../STATUS.md).

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Scaffold the API-only Next.js App Router, Drizzle ORM, and Neon PostgreSQL project in `backend/` with Bun 1.4.5, locking in the 5-table database schema, Zod request contracts, service module boundaries, and uniform 501 API route stubs verified by `bun test`, `tsc --noEmit`, and `next build`.

**Architecture:** Place all database definitions in `backend/src/db/` using `@neondatabase/serverless` WebSocket `Pool` with lazy initialization so builds and tests succeed without live DB credentials. Separate HTTP envelopes, Zod request validators, typed auth stubs, and split-bill parity stubs in `backend/src/lib/`, keeping `backend/src/app/api/**` strictly API-only with `/api/health` (`200`) and 4 uniform `501` PRD route stubs.

**Tech Stack:** Bun 1.4.5, Next.js App Router (TypeScript strict), Drizzle ORM (`drizzle-orm/neon-serverless`, `drizzle-kit`), `@neondatabase/serverless`, `ws`, `zod`, ESLint.

**Spec:** [docs/superpowers/specs/2026-12-13-bonkuin-backend-scaffold-design.md](../specs/2026-12-13-bonkuin-backend-scaffold-design.md)

## Global Constraints

- API-only in `backend/src/app/api/**/route.ts`: no web UI dashboard, Tailwind, or frontend component libraries.
- Pure Node.js/Vercel-compatible runtime inside `backend/src/` (never call `Bun.*` APIs in `src/`).
- Lazy `getDb()` initialization so top-level module imports and `next build` never require `DATABASE_URL`.
- Monetary columns (`amount`, `delivery_fee`, `total_amount`, `price`) use PostgreSQL `BIGINT` with `{ mode: 'number' }`; primary keys use `bigserial({ mode: 'number' })`.
- Split-bill contracts accept blank `title` and blank `items[].name`, optional `items[].id`, and optional calendar-valid `spent_at` (`YYYY-MM-DD`).
- Dynamic route handlers (`expenses/[id]/route.ts`) use Next.js async `params: Promise<{ id: string }>`.
- Keep `.env*` secrets excluded from Git (only commit `.env.example`).

## Review Focus

1. Importing `src/db/index.ts`, `src/db/seed.ts`, and all API route modules without `DATABASE_URL` or `DATABASE_URL_UNPOOLED` set must not throw at import time or during `next build`.
2. Calendar date validation on `month` and `spent_at` must reject impossible dates like `'2026-02-30'`, `'2026-04-31'`, or `'2026-13-01'` instead of relying only on regex.
3. `createSplitBillSchema` must handle blank `title`, blank `items[].name`, optional `items[].id`, optional `spent_at`, whitespace-only participant lists (`['   ']` on priced items -> rejected), and all zero-price item payloads (`rejected`).
4. `parseJsonBody` must catch malformed JSON, empty bodies, and primitive JSON (`"hello"`, `123`, `null`) cleanly into structured `400 INVALID_JSON` errors without uncaught exceptions.
5. `next typegen` / `tsc --noEmit` / `next build` must verify async `Promise<{ id: string }>` route handler types across all 5 `/api/**` routes cleanly under strict mode.

---

### Task 1: Project Initialization, Config, & Neon Drizzle Schema

**Files:**
- Create: `backend/package.json`, `backend/tsconfig.json`, `backend/next.config.ts`, `backend/drizzle.config.ts`, `backend/eslint.config.mjs`, `backend/.env.example`, `backend/.gitignore`
- Create: `backend/src/db/schema.ts`, `backend/src/db/index.ts`, `backend/src/db/seed.ts`

**Interfaces:**
- Produces:
  - Tables in `src/db/schema.ts`: `users`, `apiTokens`, `expenses`, `splitBills`, `splitBillItems` + exported row types
  - Lazy DB accessor in `src/db/index.ts`: `getDb(): NeonDatabase<typeof schema>` and `BonkuinDb` type
  - CLI seed entry in `src/db/seed.ts`: `export async function runSeed(): Promise<void>` (invoked only when run as entrypoint, safe to import)

- [x] **Step 1: Initialize `backend/` package manifest, configs, `.env.example`, and `.gitignore`, then run `bun install`**
- [x] **Step 2: Write `src/db/schema.ts` with all 5 PRD tables, cascade FKs, `numeric(5, 2)` tax, `jsonb` participants, and `(user_id, spent_at)` composite index**
- [x] **Step 3: Write `src/db/index.ts` (lazy `Pool` + `ws` constructor fallback) and `src/db/seed.ts` (CLI-safe skeleton)**
- [x] **Step 4: Run `bun run typecheck` inside `backend/` verifying clean TypeScript compilation**

---

### Task 2: Service Boundaries (`http.ts`, `validators.ts`, `auth.ts`, `split-calculator.ts`)

**Files:**
- Create: `backend/src/lib/http.ts`
- Create: `backend/src/lib/validators.ts`
- Create: `backend/src/lib/auth.ts`
- Create: `backend/src/lib/split-calculator.ts`
- Test: `backend/test/validators.test.ts`

**Interfaces:**
- Consumes: `zod`, `next/server` (`NextRequest`, `NextResponse`)
- Produces:
  - `http.ts`: `jsonOk`, `jsonError`, `notImplemented`, `parseJsonBody`, `HttpErrorEnvelope`
  - `validators.ts`: `loginSchema`, `monthQuerySchema`, `createExpenseSchema`, `expenseIdParamSchema`, `createSplitBillSchema`, `isValidCalendarDate`, plus inferred TypeScript types
  - `auth.ts`: `AuthUser`, `hashPassword`, `verifyPassword`, `generateApiToken`, `hashToken`, `authenticateRequest` (typed stubs throwing `NotImplementedError`)
  - `split-calculator.ts`: `SplitCalcItem`, `SplitPersonShare`, `SplitCalcResult`, `calculateSplitBill` (typed contract stub matching Dart API)

- [x] **Step 1: Write failing unit tests in `backend/test/validators.test.ts`**

Test: `loginSchema` normalization & validation; `monthQuerySchema` valid vs bad months; `createExpenseSchema` valid amounts/categories/dates vs zero/negative amounts, invalid category, impossible calendar dates (`2026-02-30`), note > 80 chars; `expenseIdParamSchema`; `createSplitBillSchema` blank title/item names, optional item `id`, optional `spent_at`, impossible `spent_at`, `tax_percent` `0..100` finite check, priced items requiring non-empty trimmed participants, at least one item `price > 0`; `parseJsonBody` valid object vs malformed JSON / primitive / null; `jsonOk` / `jsonError` / `notImplemented`.

- [x] **Step 2: Run `bun test test/validators.test.ts` to verify RED failure**
- [x] **Step 3: Implement `http.ts`, `validators.ts`, `auth.ts`, and `split-calculator.ts`**
- [x] **Step 4: Run `bun run typecheck; bun test test/validators.test.ts` to verify PASS**

---

### Task 3: API Route Stubs, Smoke Tests, & Full Scaffold Verification

**Files:**
- Create: `backend/src/app/api/health/route.ts`
- Create: `backend/src/app/api/login/route.ts`
- Create: `backend/src/app/api/expenses/route.ts`
- Create: `backend/src/app/api/expenses/[id]/route.ts`
- Create: `backend/src/app/api/split-bills/route.ts`
- Test: `backend/test/health.test.ts`

**Interfaces:**
- Consumes: `jsonOk`, `notImplemented` from `src/lib/http.ts`; typed stubs from `src/lib/auth.ts`, `src/lib/split-calculator.ts`, and `getDb` from `src/db/index.ts`

- [x] **Step 1: Write failing smoke tests in `backend/test/health.test.ts`**

Verify `GET /api/health` returns `200` with `{ ok: true, service: 'bonkuin-api' }`, verify `POST /api/login`, `GET /api/expenses`, `POST /api/expenses`, `DELETE /api/expenses/[id]` (`await Promise.resolve({ id: '1' })`), and `POST /api/split-bills` uniformly return `501` `{ error: { code: 'NOT_IMPLEMENTED', ... } }`, verify `getDb()` fails clearly without `DATABASE_URL` when called (not on module import), and verify scaffold stubs throw `NOT_IMPLEMENTED`.

- [x] **Step 2: Run `bun test test/health.test.ts` to verify RED failure**
- [x] **Step 3: Implement `/api/health` and all 4 PRD stub route handlers**
- [x] **Step 4: Run full verification inside `backend/` (`bun test`, `bun run typecheck`, `bun run lint`, `bun run build`)**
