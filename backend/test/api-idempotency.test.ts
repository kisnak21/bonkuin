import { readFileSync } from "node:fs";
import { afterAll, beforeAll, beforeEach, describe, expect, it } from "bun:test";
import { PGlite } from "@electric-sql/pglite";
import { generateDrizzleJson, generateMigration } from "drizzle-kit/api";
import { drizzle } from "drizzle-orm/pglite";
import { sql } from "drizzle-orm";
import type { BonkuinHttpDb, BonkuinTransactionClient } from "../src/db";
import * as schema from "../src/db/schema";
import {
  handleCreateExpense,
  handleUpdateExpense,
  createDrizzleExpensesStore,
} from "../src/lib/expenses-handler";
import {
  handleCreateSplitBill,
  persistSplitBillWithTx,
} from "../src/lib/split-bills-handler";

const client = new PGlite();
const db = drizzle(client, { schema });
const user = { id: 1, name: "Kresna", email: "kresna@bonkuin.id" };
const expense = { amount: 25000, category: "Ngopi", spent_at: "2026-12-15" };
const bill = {
  title: "Makan siang",
  tax_percent: 10,
  delivery_fee: 5000,
  my_name: "Aku",
  save_my_share: true,
  items: [{ name: "Nasi", price: 30000, participants: ["Aku", "Budi"] }],
};

function transaction<T>(work: (tx: BonkuinTransactionClient) => Promise<T>) {
  return db.transaction((tx) => work(tx as unknown as BonkuinTransactionClient));
}

const store = createDrizzleExpensesStore(db as unknown as BonkuinHttpDb);

function request(path: string, body: unknown, key: string | null = "save-123") {
  const headers = new Headers({ "content-type": "application/json" });
  if (key !== null) headers.set("Idempotency-Key", key);
  return new Request(`http://localhost/api/${path}`, {
    method: "POST",
    headers,
    body: JSON.stringify(body),
  });
}

const expenseDeps = { store, transaction, authenticate: async () => user };
const billDeps = {
  transaction,
  authenticate: async () => user,
  persist: (input: Parameters<typeof persistSplitBillWithTx>[1]) =>
    transaction((tx) => persistSplitBillWithTx(tx, input)),
};

beforeAll(async () => {
  const legacySchema = Object.fromEntries(
    Object.entries(schema).filter(([name]) => name !== "idempotencyRequests"),
  );
  const statements = await generateMigration(
    generateDrizzleJson({}),
    generateDrizzleJson(legacySchema),
  );
  await client.exec(statements.join(";\n"));
  const migration = readFileSync(
    new URL("../sql/001_idempotency_requests.sql", import.meta.url),
    "utf8",
  );
  await client.exec(migration);
  await client.exec(migration);
  await db.insert(schema.users).values([
    { ...user, passwordHash: "test" },
    { id: 2, name: "Budi", email: "budi@bonkuin.id", passwordHash: "test" },
  ]);
});
beforeEach(async () => {
  await client.exec(
    "TRUNCATE expenses, split_bill_items, split_bills, idempotency_requests RESTART IDENTITY CASCADE",
  );
});
afterAll(() => client.close());

describe("idempotent API writes with PostgreSQL", () => {
  it("edits only the owner's row and preserves omitted fields in PostgreSQL", async () => {
    await handleCreateExpense(request("expenses", { ...expense, note: "Kopi sore" }), expenseDeps);
    const patch = () => new Request("http://localhost/api/expenses/1", {
      method: "PATCH", headers: { "content-type": "application/json" },
      body: JSON.stringify({ amount: 40000, spent_at: "2026-11-30" }),
    });
    const foreign = await handleUpdateExpense(patch(), { id: "1" }, {
      store, authenticate: async () => ({ ...user, id: 2 }),
    });
    expect(foreign.status).toBe(404);
    const updated = await handleUpdateExpense(patch(), { id: "1" }, expenseDeps);
    expect(updated.status).toBe(200);
    expect(await updated.json()).toMatchObject({
      id: 1, amount: 40000, note: "Kopi sore", category: "Ngopi", spent_at: "2026-11-30", source: "manual",
    });
    expect(await db.select().from(schema.expenses)).toHaveLength(1);
  });

  it("replays the original expense after a lost response", async () => {
    const first = await handleCreateExpense(
      request("expenses", expense), expenseDeps,
    );
    const retry = await handleCreateExpense(
      request("expenses", expense), expenseDeps,
    );
    expect(first.status).toBe(201);
    expect(retry.status).toBe(201);
    expect(await retry.json()).toEqual(await first.json());
    expect(await db.select().from(schema.expenses)).toHaveLength(1);
  });

  it("saves one bill and one personal expense for simultaneous retries", async () => {
    const responses = await Promise.all(
      Array.from({ length: 4 }, () =>
        handleCreateSplitBill(request("split-bills", bill), billDeps)),
    );
    const bodies = await Promise.all(responses.map((response) => response.json()));
    expect(responses.map((response) => response.status)).toEqual([201, 201, 201, 201]);
    for (const body of bodies) {
      expect(body).toEqual(bodies[0]);
    }
    expect(await db.select().from(schema.splitBills)).toHaveLength(1);
    expect(await db.select().from(schema.splitBillItems)).toHaveLength(1);
    expect(await db.select().from(schema.expenses)).toHaveLength(1);
  });

  it("rejects reuse of a key with different contents", async () => {
    await handleCreateExpense(request("expenses", expense), expenseDeps);
    const response = await handleCreateExpense(
      request("expenses", { ...expense, amount: 50000 }),
      expenseDeps,
    );
    expect(response.status).toBe(409);
    expect((await response.json()).error.code).toBe("IDEMPOTENCY_CONFLICT");
    expect(await db.select().from(schema.expenses)).toHaveLength(1);
  });

  it("scopes keys by user and operation and allows new identical purchases", async () => {
    await handleCreateExpense(request("expenses", expense), expenseDeps);
    await handleCreateExpense(request("expenses", expense, "save-456"), expenseDeps);
    await handleCreateExpense(request("expenses", expense), {
      ...expenseDeps,
      authenticate: async () => ({ ...user, id: 2 }),
    });
    const response = await handleCreateSplitBill(
      request("split-bills", bill), billDeps,
    );
    expect(response.status).toBe(201);
    expect(await db.select().from(schema.expenses)).toHaveLength(4);
  });

  it("keeps legacy requests without a key working", async () => {
    const first = await handleCreateExpense(
      request("expenses", expense, null), expenseDeps,
    );
    const second = await handleCreateExpense(
      request("expenses", expense, null), expenseDeps,
    );
    expect(first.status).toBe(201);
    expect(second.status).toBe(201);
    expect(await db.select().from(schema.expenses)).toHaveLength(2);
  });

  it("rejects invalid keys before writing", async () => {
    const response = await handleCreateExpense(
      request("expenses", expense, "x".repeat(129)), expenseDeps,
    );
    expect(response.status).toBe(400);
    expect(await db.select().from(schema.expenses)).toHaveLength(0);
  });

  it("rolls back both the key and all writes so the same request can retry", async () => {
    await db.execute(sql`
      ALTER TABLE expenses ADD CONSTRAINT reject_test_expense CHECK (amount < 10000)
    `);
    const originalError = console.error;
    console.error = () => {};
    try {
      const failed = await handleCreateSplitBill(
        request("split-bills", bill), billDeps,
      );
      expect(failed.status).toBe(500);
      expect(await db.select().from(schema.splitBills)).toHaveLength(0);
      expect(await db.select().from(schema.splitBillItems)).toHaveLength(0);
      await db.execute(sql`ALTER TABLE expenses DROP CONSTRAINT reject_test_expense`);
      const retry = await handleCreateSplitBill(
        request("split-bills", bill), billDeps,
      );
      expect(retry.status).toBe(201);
      expect(await db.select().from(schema.expenses)).toHaveLength(1);
    } finally {
      console.error = originalError;
      await db.execute(sql`ALTER TABLE expenses DROP CONSTRAINT IF EXISTS reject_test_expense`);
    }
  });
});
