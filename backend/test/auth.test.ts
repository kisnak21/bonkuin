import { createHash } from "node:crypto";
import { describe, expect, it } from "bun:test";
import {
  authenticateRequest,
  extractBearerToken,
  generateApiToken,
  hashPassword,
  hashToken,
  requireAuth,
  verifyPassword,
} from "../src/lib/auth";

describe("password hashing & token helpers", () => {
  it("hashes password in scrypt salt:hash format with unique salts per call", async () => {
    const first = await hashPassword("password123");
    const second = await hashPassword("password123");

    expect(first).not.toBe(second);
    const parts = first.split(":");
    expect(parts.length).toBe(2);
    expect(parts[0]).toMatch(/^[0-9a-f]{32}$/);
    expect(parts[1]).toMatch(/^[0-9a-f]{128}$/);
  });

  it("verifies matching passwords and rejects non-matching passwords", async () => {
    const stored = await hashPassword("rahasia-bonkuin");

    expect(await verifyPassword("rahasia-bonkuin", stored)).toBe(true);
    expect(await verifyPassword("salah-total", stored)).toBe(false);
  });

  it("returns false cleanly when stored password hash is malformed", async () => {
    expect(await verifyPassword("abc", "")).toBe(false);
    expect(await verifyPassword("abc", "missing-colon")).toBe(false);
    expect(await verifyPassword("abc", "salt:not-hex!")).toBe(false);
    expect(await verifyPassword("abc", "salt:abc")).toBe(false);
  });

  it("generates distinct 32-byte tokens and hashes deterministically with SHA-256", () => {
    const tokenA = generateApiToken();
    const tokenB = generateApiToken();

    expect(tokenA).not.toBe(tokenB);
    expect(tokenA).toMatch(/^[0-9a-f]{64}$/);

    const expectedSha = createHash("sha256")
      .update(tokenA, "utf8")
      .digest("hex");
    expect(hashToken(tokenA)).toBe(expectedSha);
  });
});

describe("Bearer token extraction & request authentication", () => {
  it("extracts Bearer tokens and rejects invalid authorization headers", () => {
    expect(extractBearerToken(new Request("http://localhost"))).toBeNull();
    expect(
      extractBearerToken(
        new Request("http://localhost", {
          headers: { authorization: "Basic dXNlcjpwYXNz" },
        }),
      ),
    ).toBeNull();
    expect(
      extractBearerToken(
        new Request("http://localhost", {
          headers: { authorization: "Bearer" },
        }),
      ),
    ).toBeNull();
    expect(
      extractBearerToken(
        new Request("http://localhost", {
          headers: { authorization: "Bearer tok1 tok2" },
        }),
      ),
    ).toBeNull();
    expect(
      extractBearerToken(
        new Request("http://localhost", {
          headers: { authorization: "  bearer   abc123token  " },
        }),
      ),
    ).toBe("abc123token");
  });

  it("looks up user by SHA-256 token hash and ignores unauthenticated requests", async () => {
    let seenHash: string | null = null;
    const rawToken = "my-secret-32-byte-hex-token";
    const expectedHash = createHash("sha256")
      .update(rawToken, "utf8")
      .digest("hex");

    const user = await authenticateRequest(
      new Request("http://localhost", {
        headers: { authorization: `Bearer ${rawToken}` },
      }),
      async (tokenHash) => {
        seenHash = tokenHash;
        return { id: 1, name: "Kresna", email: "kresna@bonkuin.id" };
      },
    );

    expect(seenHash).toBe(expectedHash);
    expect(user).toEqual({
      id: 1,
      name: "Kresna",
      email: "kresna@bonkuin.id",
    });

    let lookupCalled = false;
    const missingAuth = await authenticateRequest(
      new Request("http://localhost"),
      async () => {
        lookupCalled = true;
        return null;
      },
    );
    expect(missingAuth).toBeNull();
    expect(lookupCalled).toBe(false);
  });

  it("returns 401 UNAUTHORIZED envelope from requireAuth when user is null", async () => {
    const failed = await requireAuth(
      new Request("http://localhost"),
      async () => null,
    );
    expect(failed.ok).toBe(false);
    if (!failed.ok) {
      expect(failed.response.status).toBe(401);
      expect(await failed.response.json()).toEqual({
        error: {
          code: "UNAUTHORIZED",
          message: "Sesi login tidak valid atau telah berakhir.",
        },
      });
    }

    const passed = await requireAuth(
      new Request("http://localhost"),
      async () => ({ id: 7, name: "Budi", email: "budi@bonkuin.id" }),
    );
    expect(passed.ok).toBe(true);
    if (passed.ok) {
      expect(passed.user.id).toBe(7);
    }
  });
});
