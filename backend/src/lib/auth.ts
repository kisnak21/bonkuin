import {
  createHash,
  randomBytes,
  scrypt as nodeScrypt,
  timingSafeEqual,
} from "node:crypto";
import { and, eq, gt, isNull, or } from "drizzle-orm";
import type { NextResponse } from "next/server";
import { getHttpDb } from "@/db";
import { apiTokens, users } from "@/db/schema";
import { type HttpErrorEnvelope, jsonError } from "@/lib/http";
import { sessionLifetimeMs } from "@/lib/session-policy";

export interface AuthUser {
  id: number;
  name: string;
  email: string;
}

export type TokenLookupFn = (tokenHash: string) => Promise<AuthUser | null>;
export type RequestAuthenticator = (request: Request) => Promise<AuthUser | null>;

export type RequireAuthResult =
  | { ok: true; user: AuthUser }
  | { ok: false; response: NextResponse<HttpErrorEnvelope> };

const SCRYPT_SALT_BYTES = 16;
const SCRYPT_KEY_LENGTH = 64;
const TOKEN_RANDOM_BYTES = 32;
const HEX_PATTERN = /^[0-9a-f]+$/i;
const BEARER_HEADER_PATTERN = /^Bearer\s+(\S+)$/i;

export const DUMMY_PASSWORD_HASH = `${"0".repeat(SCRYPT_SALT_BYTES * 2)}:${"0".repeat(SCRYPT_KEY_LENGTH * 2)}`;

function deriveScryptKey(
  password: string,
  salt: string,
  keyLength: number,
): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    nodeScrypt(password, salt, keyLength, (error, derivedKey) => {
      if (error) {
        reject(error);
        return;
      }
      resolve(derivedKey);
    });
  });
}

export async function hashPassword(password: string): Promise<string> {
  const salt = randomBytes(SCRYPT_SALT_BYTES).toString("hex");
  const derivedKey = await deriveScryptKey(password, salt, SCRYPT_KEY_LENGTH);
  return `${salt}:${derivedKey.toString("hex")}`;
}

export async function verifyPassword(
  password: string,
  storedHash: string,
): Promise<boolean> {
  const parts = storedHash.split(":");
  if (parts.length !== 2) {
    return false;
  }

  const [salt, expectedHex] = parts;
  if (
    !salt ||
    !expectedHex ||
    expectedHex.length % 2 !== 0 ||
    !HEX_PATTERN.test(expectedHex)
  ) {
    return false;
  }

  const expectedBuffer = Buffer.from(expectedHex, "hex");
  const derivedKey = await deriveScryptKey(
    password,
    salt,
    expectedBuffer.length,
  );
  if (derivedKey.length !== expectedBuffer.length) {
    return false;
  }

  return timingSafeEqual(derivedKey, expectedBuffer);
}

export function generateApiToken(): string {
  return randomBytes(TOKEN_RANDOM_BYTES).toString("hex");
}

export function hashToken(token: string): string {
  return createHash("sha256").update(token, "utf8").digest("hex");
}

export function extractBearerToken(request: Request): string | null {
  const header = request.headers.get("authorization");
  if (!header) {
    return null;
  }

  const match = BEARER_HEADER_PATTERN.exec(header.trim());
  return match ? match[1] : null;
}

async function defaultFindUserByTokenHash(
  tokenHash: string,
): Promise<AuthUser | null> {
  const now = new Date();
  const rows = await getHttpDb()
    .select({
      id: users.id,
      name: users.name,
      email: users.email,
    })
    .from(apiTokens)
    .innerJoin(users, eq(apiTokens.userId, users.id))
    .where(
      and(
        eq(apiTokens.tokenHash, tokenHash),
        or(
          gt(apiTokens.expiresAt, now),
          and(
            isNull(apiTokens.expiresAt),
            gt(apiTokens.createdAt, new Date(now.getTime() - sessionLifetimeMs())),
          ),
        ),
      ),
    )
    .limit(1);

  return rows[0] ?? null;
}

export async function authenticateRequest(
  request: Request,
  findUserByTokenHash: TokenLookupFn = defaultFindUserByTokenHash,
): Promise<AuthUser | null> {
  const token = extractBearerToken(request);
  if (!token) {
    return null;
  }

  return findUserByTokenHash(hashToken(token));
}

export async function requireAuth(
  request: Request,
  authenticate: RequestAuthenticator = (req) => authenticateRequest(req),
): Promise<RequireAuthResult> {
  const user = await authenticate(request);
  if (!user) {
    return {
      ok: false,
      response: jsonError(
        "UNAUTHORIZED",
        "Sesi login tidak valid atau telah berakhir.",
        401,
      ),
    };
  }

  return { ok: true, user };
}
