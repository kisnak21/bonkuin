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

describe("handleLogin", () => {
  it("returns 400 INVALID_JSON when request body is malformed", async () => {
    const store = createInMemoryLoginStore([]);
    const res = await handleLogin(
      new Request("http://localhost/api/login", {
        method: "POST",
        body: "{invalid",
      }),
      { store },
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
      { store },
    );

    expect(res.status).toBe(400);
    expect((await res.json()).error.code).toBe("VALIDATION_ERROR");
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
      { store },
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
      { store },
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

    const res = await handleLogin(
      new Request("http://localhost/api/login", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          email: "  Kresna@Bonkuin.id ",
          password: "password123",
        }),
      }),
      { store },
    );

    expect(res.status).toBe(200);
    const body = await res.json();
    expect(body.user).toEqual({
      id: 1,
      name: "Kresna",
      email: "kresna@bonkuin.id",
    });
    expect(body.token).toMatch(/^[0-9a-f]{64}$/);
    expect(body.user.passwordHash).toBeUndefined();

    expect(store.issuedTokens.length).toBe(1);
    expect(store.issuedTokens[0].userId).toBe(1);
    expect(store.issuedTokens[0].tokenHash).toBe(hashToken(body.token));
    expect(store.issuedTokens[0].tokenHash).not.toBe(body.token);
  });
});
