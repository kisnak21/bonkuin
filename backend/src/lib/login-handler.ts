import { eq } from "drizzle-orm";
import { getHttpDb } from "@/db";
import { apiTokens, users } from "@/db/schema";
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
      await getHttpDb().insert(apiTokens).values(input);
    },
  };
}

export async function handleLogin(
  request: Request,
  deps: LoginHandlerDeps = {},
) {
  const parsedBody = await parseJsonBody(request);
  if (!parsedBody.ok) {
    return parsedBody.response;
  }

  const validated = loginSchema.safeParse(parsedBody.data);
  if (!validated.success) {
    return validationError(validated.error);
  }

  const store = deps.store ?? createDrizzleLoginStore();
  try {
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
    await store.insertApiToken({
      userId: user.id,
      tokenHash: hashToken(token),
      expiresAt: null,
    });

    return jsonOk(
      {
        token,
        user: {
          id: user.id,
          name: user.name,
          email: user.email,
        },
      },
      200,
    );
  } catch (error) {
    return handleApiError("POST /api/login", error);
  }
}
