# PIN Access Implementation Plan

> **For agentic workers:** implement task-by-task using executing-plans. User explicitly requested immediate execution, one improvement at a time, without additional automated tests/analyze/build. Review code and diffs instead; do not request another execution-method approval.

**Goal:** Replace the production email/password flow with a six-digit PIN and separate recovery code while preserving existing server data.

**Architecture:** Keep account ownership and Bearer APIs. Add transactional PIN setup/recovery/unlock and an encrypted local vault; a production access controller gates the whole Navigator. Preserve legacy injected auth fixtures without exposing the old form in production.

**Tech Stack:** Flutter/BLoC, FlutterSecureStorage, cryptography 2.9, Next.js Route Handlers, Drizzle/Neon, node:crypto.

**Spec:** `docs/superpowers/specs/2026-12-25-pin-access-design.md`

## Global Constraints

- PIN exactly six decimal digits; recovery generated with 32 random bytes, separate from PIN.
- Preserve user IDs and transaction data; no anonymous owner claim, embedded passwords, plaintext secret logs, automatic live migration/deploy/reset.
- No automated tests, analyze, or application builds. Formatting/dependency resolution and read-only review are allowed.
- Preserve pre-existing pubspec.lock edits; commit only related changes.

## Review Focus

- Timeout after successful recovery must allow retry with the same new identity/code.
- Backgrounding during unlock/setup must hide all routes and ignore a late unlock completion.
- Wrong code/PIN, unreadable storage, and server credential rejection must never enter Home via offline fallback.
- Native save/share and screen transitions must not lose the private navigation/form state under the lock overlay.
- Existing v1 backups and legacy sessions must retain a documented path into PIN access.

### Task 1: Server access and activation

**Files:** `backend/src/db/schema.ts`, `backend/sql/003_personal_access.sql`, `backend/src/lib/personal-access*.ts`, `backend/src/app/api/access/{setup,unlock}/route.ts`, `backend/src/db/prepare-pin.ts`, `backend/src/lib/login-handler.ts`, `backend/src/lib/login-rate-limit.ts`, `backend/src/db/index.ts`, `backend/package.json`.

**Interfaces:** setup request `{access_id,pin,recovery_code,previous_recovery_code?}`, unlock `{access_id,pin}`; both return `{token,expires_at,user}`. All secrets are parsed with strict bounded schemas. CLI writes a private `.bonkuin-recovery` file and prints only its path.

- [x] Add additive schema/SQL and transactional handlers with serialized account updates and request replay checks.
- [x] Add scoped auth rate limiting, private-error transaction logging, and disable password login for initialized PIN accounts.
- [x] Add activation CLI with create-only default and explicit reset, without executing it on the live DB.
- [x] Review authority checks, races, response shape, and no-secret logging.

### Task 2: Encrypted vault and access controller

**Files:** `mobile/lib/data/storage/pin_vault*.dart`, `mobile/lib/data/storage/session_storage.dart`, `mobile/lib/features/access/access_controller.dart`, `mobile/lib/features/access/access_state.dart`, `mobile/pubspec.yaml` and related lock entries.

**Interfaces:** vault read/create/unlock/update operations; controller initialize/createPin/unlock/recover/acknowledgeRecovery/lock; memory session storage implements existing SessionStorage.

- [x] Add cryptography dependency, preserve unrelated dependency edits, implement validated vault with persistent throttling and pending provisioning.
- [x] Implement controller with legacy enrollment, clean-install recovery, idempotent retries, scoped offline fallback, and operation epochs.
- [x] Review atomic local writes, storage failure handling, and foreground/background races.

### Task 3: Production PIN interface and lifecycle

**Files:** `mobile/lib/features/access/access_gate.dart`, `mobile/lib/features/access/access_screen.dart`, `mobile/lib/app/app.dart`, `mobile/lib/features/home/home_screen.dart`, `mobile/lib/features/home/widgets/home_top_bar.dart`.

- [x] Add setup/confirm, unlock, recover, recovery confirmation, and retry UI using existing theme/components.
- [x] Wire production memory sessions/controller and private Home; keep injected legacy auth fixtures available.
- [x] Put the lock overlay above Navigator with focus/semantics/pointer blocking and retain private route state.
- [x] Replace production logout action with lock, retaining pending-delete handling.
- [x] Format changed Dart files only, review back navigation, busy guards, and lifecycle behavior without running the app/tests/build.

### Task 4: Backup compatibility, docs, and review

**Files:** `backend/src/db/backup-{format,database}.ts`, `docs/PIN_ACCESS.md`, `README.md`, `mobile/README.md`, `docs/STATUS.md`, `docs/PERSONAL_RELEASE.md`, `docs/EXPORT_AND_BACKUP.md`, `prd.md`, `.gitignore`, `backend/.env.example`.

- [x] Write v2 backups including access metadata and accept v1 backups with a documented activation path.
- [x] Update setup/migration/recovery instructions and separate implemented status from unrun deployment/runtime verification.
- [x] Obtain a read-only whole-change review, fix material findings, inspect diff/secret exclusions, and commit related work after review.
