import { afterEach, describe, expect, it } from "bun:test";
import { NextRequest } from "next/server";
import { DELETE as deleteExpense } from "../src/app/api/expenses/[id]/route";
import {
  GET as getExpenses,
  POST as postExpenses,
} from "../src/app/api/expenses/route";
import { GET as getHealth } from "../src/app/api/health/route";
import { POST as postLogin } from "../src/app/api/login/route";
import { POST as postSplitBills } from "../src/app/api/split-bills/route";
import {
  executeTransactionWithClient,
  getHttpDb,
  withTransactionDb,
} from "../src/db";
import { runSeed } from "../src/db/seed";
import { checkHealthResponse } from "../src/lib/health";
import {
  AuthNotImplementedError,
  authenticateRequest,
  generateApiToken,
  hashPassword,
  hashToken,
  verifyPassword,
} from "../src/lib/auth";
import {
  calculateSplitBill,
  SplitCalculatorNotImplementedError,
} from "../src/lib/split-calculator";

describe("API route stubs & Neon DB wiring", () => {
  const originalDatabaseUrl = process.env.DATABASE_URL;

  afterEach(() => {
    if (originalDatabaseUrl === undefined) {
      delete process.env.DATABASE_URL;
    } else {
      process.env.DATABASE_URL = originalDatabaseUrl;
    }
  });

  it("returns 200 connected from checkHealthResponse when database probe succeeds", async () => {
    const response = await checkHealthResponse(async () => {});
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({
      ok: true,
      service: "bonkuin-api",
      database: "connected",
    });
  });

  it("returns 503 DB_UNAVAILABLE from GET /api/health when DATABASE_URL is missing and redacts secret URLs in logs", async () => {
    delete process.env.DATABASE_URL;
    const response = await getHealth();
    expect(response.status).toBe(503);
    const body = await response.json();
    expect(body.error.code).toBe("DB_UNAVAILABLE");
    expect(JSON.stringify(body)).not.toContain("DATABASE_URL");

    const loggedArgs: unknown[] = [];
    const origError = console.error;
    console.error = (...args: unknown[]) => {
      loggedArgs.push(...args);
    };
    try {
      const secretErrRes = await checkHealthResponse(async () => {
        throw new Error(
          "connect postgresql://admin:supersecret@ep-1.neon.tech/neondb?sslmode=require failed",
        );
      });
      expect(secretErrRes.status).toBe(503);
      expect(JSON.stringify(await secretErrRes.json())).not.toContain(
        "supersecret",
      );
      expect(JSON.stringify(loggedArgs)).not.toContain("supersecret");
    } finally {
      console.error = origError;
    }
  });

  it("wraps work inside db.transaction, listens for pool errors, and never masks work errors on pool.end", async () => {
    let txCalled = false;
    let errorHandlerAttached = false;
    const fakePool = {
      on(event: string, listener: (err: unknown) => void) {
        if (event === "error" && typeof listener === "function") {
          errorHandlerAttached = true;
        }
        return this;
      },
      async end() {
        throw new Error("pool close failed");
      },
    };
    const fakeDb = {
      async transaction<T>(fn: (tx: unknown) => Promise<T>): Promise<T> {
        txCalled = true;
        return fn(fakeDb);
      },
    };

    await expect(
      executeTransactionWithClient(fakePool, fakeDb, async () => {
        throw new Error("original sql failure");
      }),
    ).rejects.toThrow("original sql failure");
    expect(txCalled).toBe(true);
    expect(errorHandlerAttached).toBe(true);
  });

  it("imports seed entrypoint cleanly without DB environment variables", () => {
    delete process.env.DATABASE_URL;
    delete process.env.DATABASE_URL_UNPOOLED;
    expect(typeof runSeed).toBe("function");
  });

  it("returns consistent 501 NOT_IMPLEMENTED stubs for all 4 PRD endpoints", async () => {
    const loginRes = await postLogin();
    expect(loginRes.status).toBe(501);
    expect((await loginRes.json()).error.code).toBe("NOT_IMPLEMENTED");

    const getExpRes = await getExpenses();
    expect(getExpRes.status).toBe(501);
    expect((await getExpRes.json()).error.code).toBe("NOT_IMPLEMENTED");

    const postExpRes = await postExpenses();
    expect(postExpRes.status).toBe(501);
    expect((await postExpRes.json()).error.code).toBe("NOT_IMPLEMENTED");

    const delExpRes = await deleteExpense(
      new NextRequest("http://localhost/api/expenses/1", { method: "DELETE" }),
      { params: Promise.resolve({ id: "1" }) },
    );
    expect(delExpRes.status).toBe(501);
    expect((await delExpRes.json()).error.code).toBe("NOT_IMPLEMENTED");

    const splitRes = await postSplitBills();
    expect(splitRes.status).toBe(501);
    expect((await splitRes.json()).error.code).toBe("NOT_IMPLEMENTED");
  });

  it("throws descriptive error from DB helpers only when called without DATABASE_URL", async () => {
    delete process.env.DATABASE_URL;
    expect(() => getHttpDb()).toThrow("Missing DATABASE_URL");
    await expect(withTransactionDb(async () => true)).rejects.toThrow(
      "Missing DATABASE_URL",
    );
  });

  it("exposes explicit typed scaffold stubs for auth and split calculator", async () => {
    expect(() => generateApiToken()).toThrow(AuthNotImplementedError);
    expect(() => hashToken("abc")).toThrow(AuthNotImplementedError);
    await expect(hashPassword("secret")).rejects.toThrow(
      AuthNotImplementedError,
    );
    await expect(verifyPassword("secret", "hash")).rejects.toThrow(
      AuthNotImplementedError,
    );
    await expect(
      authenticateRequest(new Request("http://localhost")),
    ).rejects.toThrow(AuthNotImplementedError);

    expect(() =>
      calculateSplitBill({ items: [], taxPercent: 0, deliveryFee: 0 }),
    ).toThrow(SplitCalculatorNotImplementedError);
  });
});
