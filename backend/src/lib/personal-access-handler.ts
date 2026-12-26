import { and, eq, gt, isNull, or, sql } from "drizzle-orm";
import { z } from "zod";
import { type BonkuinTransactionClient, withTransactionDb } from "@/db";
import { apiTokens, personalAccess, users } from "@/db/schema";
import { DUMMY_PASSWORD_HASH, extractBearerToken, generateApiToken, hashPassword, hashToken, verifyPassword } from "./auth";
import { jsonError, jsonOk, parseJsonBody, validationError } from "./http";
import { checkAuthRateLimit } from "./login-rate-limit";
import { accessIdSchema, PersonalAccessError, pinSchema, recoveryCodeHash, recoveryCodeSchema } from "./personal-access";
import { sessionLifetimeMs } from "./session-policy";

const setupSchema = z.object({
  access_id: accessIdSchema,
  pin: pinSchema,
  recovery_code: recoveryCodeSchema,
  previous_recovery_code: recoveryCodeSchema.optional(),
}).strict();
const unlockSchema = z.object({ access_id: accessIdSchema, pin: pinSchema }).strict();
const invalidAccess = () => new PersonalAccessError("ACCESS_INVALID", "Akses tidak valid. Gunakan kode pemulihan bila perlu.", 401);

export async function lockAccount(tx: BonkuinTransactionClient, userId: number) {
  await tx.execute(sql`select id from ${users} where ${users.id} = ${userId} for update`);
}

async function issueSession(tx: BonkuinTransactionClient, userId: number) {
  const [user] = await tx.select({ id: users.id, name: users.name, email: users.email })
    .from(users).where(eq(users.id, userId)).limit(1);
  if (!user) throw invalidAccess();
  const now = new Date();
  const token = generateApiToken();
  const expiresAt = new Date(now.getTime() + sessionLifetimeMs());
  await tx.delete(apiTokens).where(and(eq(apiTokens.userId, userId), sql`${apiTokens.expiresAt} <= ${now}`));
  await tx.insert(apiTokens).values({ userId, tokenHash: hashToken(token), expiresAt });
  return { token, expires_at: expiresAt.toISOString(), user };
}

export async function findLegacyUser(tx: BonkuinTransactionClient, token: string | null) {
  if (!token) return null;
  const now = new Date();
  const [row] = await tx.select({ userId: apiTokens.userId }).from(apiTokens).where(and(
    eq(apiTokens.tokenHash, hashToken(token)),
    or(gt(apiTokens.expiresAt, now), and(isNull(apiTokens.expiresAt),
      gt(apiTokens.createdAt, new Date(now.getTime() - sessionLifetimeMs())))),
  )).limit(1);
  return row?.userId ?? null;
}

export function accessFailure(error: unknown) {
  if (error instanceof PersonalAccessError) return jsonError(error.code, error.message, error.status);
  // SQL exceptions may include PINs or recovery material in parameters.
  console.error("Personal access operation failed; private details omitted.");
  return jsonError("ACCESS_UNAVAILABLE", "Akses belum dapat diproses. Periksa koneksi dan penerapan backend PIN.", 503);
}

export async function rateLimit(request: Request, identity: string, setup: boolean) {
  const retry = await checkAuthRateLimit(request, identity, setup
    ? { account: 10, ip: 30, scope: "access-setup" }
    : { account: 30, ip: 120, scope: "access-unlock" });
  if (retry === null) return null;
  const response = jsonError("ACCESS_RATE_LIMITED", "Terlalu banyak percobaan. Tunggu beberapa menit lalu coba lagi.", 429);
  response.headers.set("Retry-After", String(retry));
  return response;
}

export async function handleAccessSetup(request: Request) {
  const body = await parseJsonBody(request, 4096);
  if (!body.ok) return body.response;
  const parsed = setupSchema.safeParse(body.data);
  if (!parsed.success) return validationError(parsed.error);
  const input = parsed.data;
  try {
    const previousHash = input.previous_recovery_code ? recoveryCodeHash(input.previous_recovery_code) : null;
    const limited = await rateLimit(request, previousHash ?? input.access_id, true);
    if (limited) return limited;
    const recoveryHash = recoveryCodeHash(input.recovery_code);
    const pinHash = await hashPassword(input.pin);
    const legacyToken = extractBearerToken(request);
    const result = await withTransactionDb(async (tx) => {
      await tx.execute(sql`set local lock_timeout = '5s'`);
      const [candidate] = await tx.select().from(personalAccess).where(or(
        and(eq(personalAccess.accessId, input.access_id), eq(personalAccess.recoveryHash, recoveryHash)),
        ...(previousHash ? [eq(personalAccess.recoveryHash, previousHash)] : []),
      )).limit(1);
      const userId = candidate?.userId ?? (previousHash ? null : await findLegacyUser(tx, legacyToken));
      if (userId === null) throw invalidAccess();
      await lockAccount(tx, userId);
      const [current] = await tx.select().from(personalAccess).where(eq(personalAccess.userId, userId)).limit(1);
      // A response lost after commit can be requested again with the same local vault.
      if (current?.accessId === input.access_id && current.recoveryHash === recoveryHash && current.pinHash) {
        if (!await verifyPassword(input.pin, current.pinHash)) throw invalidAccess();
        return issueSession(tx, userId);
      }
      if (previousHash) {
        if (!current || current.recoveryHash !== previousHash) throw invalidAccess();
      } else {
        if (await findLegacyUser(tx, legacyToken) !== userId) throw invalidAccess();
        if (current) throw new PersonalAccessError("RECOVERY_REQUIRED", "Akses PIN sudah disiapkan. Gunakan kode aktivasi atau pemulihan.", 409);
      }
      await tx.insert(personalAccess).values({ userId, accessId: input.access_id, pinHash, recoveryHash })
        .onConflictDoUpdate({ target: personalAccess.userId, set: {
          accessId: input.access_id, pinHash, recoveryHash, updatedAt: new Date(),
        } });
      await tx.delete(apiTokens).where(eq(apiTokens.userId, userId));
      return issueSession(tx, userId);
    }, { sensitiveErrors: true });
    return jsonOk(result);
  } catch (error) {
    return accessFailure(error);
  }
}

export async function handleAccessUnlock(request: Request) {
  const body = await parseJsonBody(request, 4096);
  if (!body.ok) return body.response;
  const parsed = unlockSchema.safeParse(body.data);
  if (!parsed.success) return validationError(parsed.error);
  try {
    const limited = await rateLimit(request, parsed.data.access_id, false);
    if (limited) return limited;
    const result = await withTransactionDb(async (tx) => {
      await tx.execute(sql`set local lock_timeout = '5s'`);
      const [candidate] = await tx.select().from(personalAccess)
        .where(eq(personalAccess.accessId, parsed.data.access_id)).limit(1);
      if (!candidate) {
        await verifyPassword(parsed.data.pin, DUMMY_PASSWORD_HASH);
        throw invalidAccess();
      }
      await lockAccount(tx, candidate.userId);
      const [current] = await tx.select().from(personalAccess).where(eq(personalAccess.userId, candidate.userId)).limit(1);
      if (!current || current.accessId !== parsed.data.access_id || !current.pinHash ||
          !await verifyPassword(parsed.data.pin, current.pinHash)) throw invalidAccess();
      return issueSession(tx, candidate.userId);
    }, { sensitiveErrors: true });
    return jsonOk(result);
  } catch (error) {
    return accessFailure(error);
  }
}
