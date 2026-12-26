import { eq, sql } from "drizzle-orm";
import { getHttpDb, withTransactionDb } from "@/db";
import { apiTokens, personalAccess, users } from "@/db/schema";
import { PersonalAccessError } from "./personal-access";
import {
  DUMMY_PASSWORD_HASH,
  generateApiToken,
  hashToken,
  verifyPassword,
} from "@/lib/auth";
import {
  handleApiError,
  jsonError,
  jsonOk,
  parseJsonBody,
  validationError,
} from "@/lib/http";
import { loginSchema } from "@/lib/validators";
import {
  checkLoginRateLimit,
  type LoginRateLimiter,
} from "@/lib/login-rate-limit";
import { sessionLifetimeMs } from "@/lib/session-policy";

export interface LoginUserRecord {
  id: number;
  name: string;
  email: string;
  passwordHash: string;
}

export interface LoginStore {
  findUserByEmail(email: string): Promise<LoginUserRecord | null>;
  insertApiToken(input: {
    userId: number;
    tokenHash: string;
    expiresAt: Date | null;
  }): Promise<void>;
}

export interface LoginHandlerDeps {
  store?: LoginStore;
  rateLimit?: LoginRateLimiter;
  now?: () => Date;
}

function createDrizzleLoginStore(): LoginStore {
  return {
    async findUserByEmail(email) {
      const rows = await getHttpDb()
        .select({
          id: users.id,
          name: users.name,
          email: users.email,
          passwordHash: users.passwordHash,
        })
        .from(users)
        .where(eq(users.email, email))
        .limit(1);
      return rows[0] ?? null;
    },
    async insertApiToken(input) {
      await withTransactionDb(async (tx) => {
        await tx.execute(sql`select id from ${users} where ${users.id} = ${input.userId} for update`);
        const [access] = await tx.select().from(personalAccess).where(eq(personalAccess.userId, input.userId)).limit(1);
        if (access) {
          throw new PersonalAccessError(
            access.pinHash ? "PIN_LOGIN_REQUIRED" : "DEVICE_ACCESS_REQUIRED",
            access.pinHash
              ? "Gunakan PIN atau kode pemulihan untuk membuka aplikasi."
              : "Hubungkan HP menggunakan kode aktivasi/pemulihan terbaru.",
            403,
          );
        }
        await tx.insert(apiTokens).values(input);
      }, { sensitiveErrors: true });
    },
  };
}

export async function handleLogin(
  request: Request,
  deps: LoginHandlerDeps = {},
) {
  const parsedBody = await parseJsonBody(request, 4096);
  if (!parsedBody.ok) {
    return parsedBody.response;
  }

  const validated = loginSchema.safeParse(parsedBody.data);
  if (!validated.success) {
    return validationError(validated.error);
  }

  try {
    const retryAfter = await (deps.rateLimit ?? checkLoginRateLimit)(
      request,
      validated.data.email,
    );
    if (retryAfter !== null) {
      const response = jsonError(
        "LOGIN_RATE_LIMITED",
        "Terlalu banyak percobaan masuk. Coba lagi dalam beberapa menit.",
        429,
      );
      response.headers.set("Retry-After", String(retryAfter));
      return response;
    }
    const store = deps.store ?? createDrizzleLoginStore();
    const user = await store.findUserByEmail(validated.data.email);
    const passwordMatches = user
      ? await verifyPassword(validated.data.password, user.passwordHash)
      : await verifyPassword(validated.data.password, DUMMY_PASSWORD_HASH).then(
          () => false,
        );

    if (!user || !passwordMatches) {
      return jsonError(
        "INVALID_CREDENTIALS",
        "Email atau kata sandi salah.",
        401,
      );
    }

    const token = generateApiToken();
    const expiresAt = new Date(
      (deps.now?.() ?? new Date()).getTime() + sessionLifetimeMs(),
    );
    await store.insertApiToken({
      userId: user.id,
      tokenHash: hashToken(token),
      expiresAt,
    });

    return jsonOk(
      {
        token,
        expires_at: expiresAt.toISOString(),
        user: {
          id: user.id,
          name: user.name,
          email: user.email,
        },
      },
      200,
    );
  } catch (error) {
    if (error instanceof PersonalAccessError) return jsonError(error.code, error.message, error.status);
    return handleApiError("POST /api/login", error);
  }
}
