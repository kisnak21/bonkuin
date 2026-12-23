import { describe, expect, it } from "bun:test";
import { hashPassword, hashToken } from "../src/lib/auth";
import { handleLogin, type LoginStore } from "../src/lib/login-handler";

function createInMemoryLoginStore(
  initialUsers: Array<{
    id: number;
    name: string;
    email: string;
    passwordHash: string;
  }>,
): LoginStore & {
  issuedTokens: Array<{
    userId: number;
    tokenHash: string;
    expiresAt: Date | null;
  }>;
} {
  const issuedTokens: Array<{
    userId: number;
    tokenHash: string;
    expiresAt: Date | null;
  }> = [];

  return {
    issuedTokens,
    async findUserByEmail(email) {
      return initialUsers.find((user) => user.email === email) ?? null;
    },
    async insertApiToken(input) {
      issuedTokens.push(input);
    },
  };
}

const allowLoginRateLimit = async () => null;

describe("handleLogin", () => {
  it("returns 400 INVALID_JSON when request body is malformed", async () => {
    const store = createInMemoryLoginStore([]);
    const res = await handleLogin(
      new Request("http://localhost/api/login", {
        method: "POST",
        body: "{invalid",
      }),
      { store, rateLimit: allowLoginRateLimit },
    );

    expect(res.status).toBe(400);
    expect((await res.json()).error.code).toBe("INVALID_JSON");
  });

  it("returns 400 VALIDATION_ERROR for invalid email or missing password", async () => {
    const store = createInMemoryLoginStore([]);
    const res = await handleLogin(
      new Request("http://localhost/api/login", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ email: "bukan-email", password: "" }),
      }),
      { store, rateLimit: allowLoginRateLimit },
    );

    expect(res.status).toBe(400);
    expect((await res.json()).error.code).toBe("VALIDATION_ERROR");
  });

  it("returns 429 LOGIN_RATE_LIMITED with Retry-After when throttled", async () => {
    const store = createInMemoryLoginStore([]);
    const res = await handleLogin(
      new Request("http://localhost/api/login", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          email: "kresna@bonkuin.id",
          password: "password123",
        }),
      }),
      { store, rateLimit: async () => 180 },
    );

    expect(res.status).toBe(429);
    expect(res.headers.get("Retry-After")).toBe("180");
    expect((await res.json()).error.code).toBe("LOGIN_RATE_LIMITED");
  });

  it("returns 401 INVALID_CREDENTIALS for unknown email or wrong password", async () => {
    const passwordHash = await hashPassword("password123");
    const store = createInMemoryLoginStore([
      {
        id: 1,
        name: "Kresna",
        email: "kresna@bonkuin.id",
        passwordHash,
      },
    ]);

    const unknownEmailRes = await handleLogin(
      new Request("http://localhost/api/login", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          email: "nobody@bonkuin.id",
          password: "password123",
        }),
      }),
      { store, rateLimit: allowLoginRateLimit },
    );
    expect(unknownEmailRes.status).toBe(401);
    expect((await unknownEmailRes.json()).error.code).toBe(
      "INVALID_CREDENTIALS",
    );

    const wrongPassRes = await handleLogin(
      new Request("http://localhost/api/login", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          email: "kresna@bonkuin.id",
          password: "wrong-password",
        }),
      }),
      { store, rateLimit: allowLoginRateLimit },
    );
    expect(wrongPassRes.status).toBe(401);
    expect((await wrongPassRes.json()).error.code).toBe("INVALID_CREDENTIALS");
    expect(store.issuedTokens.length).toBe(0);
  });

  it("issues raw Bearer token, stores only SHA-256 hash, and returns sanitized user profile", async () => {
    const passwordHash = await hashPassword("password123");
    const store = createInMemoryLoginStore([
      {
        id: 1,
        name: "Kresna",
        email: "kresna@bonkuin.id",
        passwordHash,
      },
    ]);
    const fixedNow = new Date("2026-12-23T00:00:00.000Z");

    const res = await handleLogin(
      new Request("http://localhost/api/login", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          email: "  Kresna@Bonkuin.id ",
          password: "password123",
        }),
      }),
      { store, rateLimit: allowLoginRateLimit, now: () => fixedNow },
    );

    expect(res.status).toBe(200);
    const body = await res.json();
    expect(body.user).toEqual({
      id: 1,
      name: "Kresna",
      email: "kresna@bonkuin.id",
    });
    expect(body.token).toMatch(/^[0-9a-f]{64}$/);
    expect(body.expires_at).toBe("2027-01-22T00:00:00.000Z");
    expect(body.user.passwordHash).toBeUndefined();

    expect(store.issuedTokens.length).toBe(1);
    expect(store.issuedTokens[0].userId).toBe(1);
    expect(store.issuedTokens[0].tokenHash).toBe(hashToken(body.token));
    expect(store.issuedTokens[0].tokenHash).not.toBe(body.token);
    expect(store.issuedTokens[0].expiresAt?.toISOString()).toBe(
      "2027-01-22T00:00:00.000Z",
    );
  });
});
