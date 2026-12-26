import { and, eq, lte, or, sql } from "drizzle-orm";
import { z } from "zod";
import { type BonkuinTransactionClient, withTransactionDb } from "@/db";
import { apiTokens, personalAccess, users } from "@/db/schema";
import { extractBearerToken, hashToken } from "./auth";
import { jsonOk, parseJsonBody, validationError } from "./http";
import { accessIdSchema, PersonalAccessError, recoveryCodeHash, recoveryCodeSchema } from "./personal-access";
import { accessFailure, findLegacyUser, lockAccount, rateLimit } from "./personal-access-handler";

const DEVICE_SESSION_MS = 365 * 24 * 60 * 60 * 1000;
const setupSchema = z.object({
  access_id: accessIdSchema,
  device_token: z.string().regex(/^[0-9a-f]{64}$/),
  recovery_code: recoveryCodeSchema,
  previous_recovery_code: recoveryCodeSchema.optional(),
}).strict();
const refreshSchema = z.object({}).strict();
const invalidAccess = () => new PersonalAccessError(
  "ACCESS_INVALID", "Kode aktivasi/pemulihan tidak berlaku. Gunakan kode terbaru yang masih aktif.", 401,
);

async function profile(tx: BonkuinTransactionClient, userId: number) {
  const [user] = await tx.select({ id: users.id, name: users.name, email: users.email })
    .from(users).where(eq(users.id, userId)).limit(1);
  if (!user) throw invalidAccess();
  return user;
}

export async function handleDeviceAccessSetup(request: Request) {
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
    const tokenHash = hashToken(input.device_token);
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

      // Return the same still-valid token after a lost setup response. A revoked
      // token must never be recreated by an old provisioning retry.
      if (current?.accessId === input.access_id && current.recoveryHash === recoveryHash) {
        if (await findLegacyUser(tx, input.device_token) !== userId) throw invalidAccess();
        const [existing] = await tx.select({ expiresAt: apiTokens.expiresAt }).from(apiTokens)
          .where(and(eq(apiTokens.userId, userId), eq(apiTokens.tokenHash, tokenHash))).limit(1);
        if (!existing?.expiresAt) throw invalidAccess();
        return { token: input.device_token, expires_at: existing.expiresAt.toISOString(), user: await profile(tx, userId) };
      }

      if (previousHash) {
        if (!current || current.recoveryHash !== previousHash) throw invalidAccess();
      } else if (await findLegacyUser(tx, legacyToken) !== userId) {
        throw invalidAccess();
      }
      await tx.insert(personalAccess).values({
        userId, accessId: input.access_id, pinHash: null, recoveryHash,
      }).onConflictDoUpdate({ target: personalAccess.userId, set: {
        accessId: input.access_id, pinHash: null, recoveryHash, updatedAt: new Date(),
      } });
      await tx.delete(apiTokens).where(eq(apiTokens.userId, userId));
      const expiresAt = new Date(Date.now() + DEVICE_SESSION_MS);
      await tx.insert(apiTokens).values({ userId, tokenHash, expiresAt });
      return { token: input.device_token, expires_at: expiresAt.toISOString(), user: await profile(tx, userId) };
    }, { sensitiveErrors: true });
    return jsonOk(result);
  } catch (error) {
    return accessFailure(error);
  }
}

export async function handleDeviceAccessRefresh(request: Request) {
  const body = await parseJsonBody(request, 1024);
  if (!body.ok) return body.response;
  const parsed = refreshSchema.safeParse(body.data);
  if (!parsed.success) return validationError(parsed.error);
  const token = extractBearerToken(request);
  if (!token) return accessFailure(invalidAccess());
  try {
    const tokenHash = hashToken(token);
    const limited = await rateLimit(request, tokenHash, false);
    if (limited) return limited;
    const result = await withTransactionDb(async (tx) => {
      await tx.execute(sql`set local lock_timeout = '5s'`);
      const userId = await findLegacyUser(tx, token);
      if (userId === null) throw invalidAccess();
      await lockAccount(tx, userId);
      if (await findLegacyUser(tx, token) !== userId) throw invalidAccess();
      const expiresAt = new Date(Date.now() + DEVICE_SESSION_MS);
      await tx.update(apiTokens).set({ expiresAt }).where(and(
        eq(apiTokens.userId, userId), eq(apiTokens.tokenHash, tokenHash),
      ));
      await tx.delete(apiTokens).where(and(eq(apiTokens.userId, userId), lte(apiTokens.expiresAt, new Date())));
      return { token, expires_at: expiresAt.toISOString(), user: await profile(tx, userId) };
    }, { sensitiveErrors: true });
    return jsonOk(result);
  } catch (error) {
    return accessFailure(error);
  }
}
