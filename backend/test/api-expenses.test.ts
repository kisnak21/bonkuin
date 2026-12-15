import { describe, expect, it } from "bun:test";
import type { ExpenseRow } from "../src/db/schema";
import {
  getMonthDateRange,
  handleCreateExpense,
  handleDeleteExpense,
  handleGetExpenses,
  handleUpdateExpense,
  type ExpensesStore,
} from "../src/lib/expenses-handler";
import type { AuthUser } from "../src/lib/auth";
import * as expenseRoutes from "../src/app/api/expenses/[id]/route";
import { NextRequest } from "next/server";

function createInMemoryExpensesStore(
  initialRows: ExpenseRow[] = [],
): ExpensesStore & { rows: ExpenseRow[] } {
  const rows = [...initialRows];
  let nextId = rows.reduce((max, row) => Math.max(max, row.id), 0) + 1;

  return {
    rows,
    async listByMonth({ userId, startDate, nextMonthStartDate }) {
      return rows
        .filter(
          (row) =>
            row.userId === userId &&
            row.spentAt >= startDate &&
            row.spentAt < nextMonthStartDate,
        )
        .sort((a, b) => {
          if (b.spentAt !== a.spentAt) {
            return b.spentAt.localeCompare(a.spentAt);
          }
          return b.id - a.id;
        });
    },
    async createExpense(input) {
      const created: ExpenseRow = {
        id: nextId++,
        userId: input.userId,
        amount: input.amount,
        category: input.category,
        note: input.note,
        spentAt: input.spentAt,
        source: input.source,
        createdAt: new Date("2026-12-13T10:00:00.000Z"),
      };
      rows.push(created);
      return created;
    },
    async deleteOwnedExpense({ id, userId }) {
      const index = rows.findIndex(
        (row) => row.id === id && row.userId === userId,
      );
      if (index === -1) {
        return false;
      }
      rows.splice(index, 1);
      return true;
    },
    async updateOwnedExpense({ id, userId, changes }) {
      const index = rows.findIndex((row) => row.id === id && row.userId === userId);
      if (index === -1) return null;
      const original = rows[index];
      rows[index] = {
        ...original,
        amount: changes.amount ?? original.amount,
        category: changes.category ?? original.category,
        note: changes.note === undefined ? original.note : changes.note,
        spentAt: changes.spent_at ?? original.spentAt,
      };
      return rows[index];
    },
  };
}

const demoUser: AuthUser = {
  id: 1,
  name: "Kresna",
  email: "kresna@bonkuin.id",
};

it("exposes an authenticated PATCH endpoint for existing expenses", async () => {
  const patch = Reflect.get(expenseRoutes, "PATCH") as
    ((request: NextRequest, context: { params: Promise<{ id: string }> }) => Promise<Response>) | undefined;
  const response = await patch?.(
    new NextRequest("http://localhost/api/expenses/1", { method: "PATCH", body: "{}" }),
    { params: Promise.resolve({ id: "1" }) },
  );
  expect(response?.status).toBe(401);
});

describe("getMonthDateRange", () => {
  it("computes inclusive start and exclusive next month boundary including year rollover", () => {
    expect(getMonthDateRange("2026-12")).toEqual({
      startDate: "2026-12-01",
      nextMonthStartDate: "2027-01-01",
    });
    expect(getMonthDateRange("2026-02")).toEqual({
      startDate: "2026-02-01",
      nextMonthStartDate: "2026-03-01",
    });
  });
});

describe("PATCH /api/expenses/[id] handler", () => {
  const original: ExpenseRow = {
    id: 7, userId: 1, amount: 25000, category: "Ngopi", note: "Kopi sore",
    spentAt: "2026-12-15", source: "split_bill", createdAt: new Date("2026-12-15T01:00:00Z"),
  };
  function patch(changes: unknown) {
    return new Request("http://localhost/api/expenses/7", {
      method: "PATCH", headers: { "content-type": "application/json" },
      body: JSON.stringify(changes),
    });
  }

  it("updates amount, category, note and date while preserving the record identity and source", async () => {
    const store = createInMemoryExpensesStore([original]);
    const response = await handleUpdateExpense(patch({
      amount: 40000, category: "Makan", note: "  Makan sore  ", spent_at: "2026-11-30",
    }), { id: "7" }, { store, authenticate: async () => demoUser });
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({
      id: 7, amount: 40000, category: "Makan", note: "Makan sore", spent_at: "2026-11-30",
      source: "split_bill", created_at: "2026-12-15T01:00:00.000Z",
    });
    expect(store.rows).toHaveLength(1);
  });

  it("leaves omitted fields intact and allows clearing the note", async () => {
    const store = createInMemoryExpensesStore([original]);
    await handleUpdateExpense(patch({ amount: 30000 }), { id: "7" }, {
      store, authenticate: async () => demoUser,
    });
    expect(store.rows[0].note).toBe("Kopi sore");
    const response = await handleUpdateExpense(patch({ note: null }), { id: "7" }, {
      store, authenticate: async () => demoUser,
    });
    expect(response.status).toBe(200);
    expect(store.rows[0]).toEqual({ ...original, amount: 30000, note: null });
  });

  it("returns 404 for a different owner's expense or a missing record", async () => {
    const store = createInMemoryExpensesStore([original]);
    const response = await handleUpdateExpense(patch({ amount: 30000 }), { id: "7" }, {
      store, authenticate: async () => ({ ...demoUser, id: 2 }),
    });
    expect(response.status).toBe(404);
    expect(store.rows[0]).toEqual(original);
    const missing = await handleUpdateExpense(patch({ amount: 30000 }), { id: "8" }, {
      store, authenticate: async () => demoUser,
    });
    expect(missing.status).toBe(404);
  });

  it("rejects empty patches, invalid values, impossible dates and protected fields", async () => {
    const store = createInMemoryExpensesStore([original]);
    for (const changes of [{}, { amount: 0 }, { spent_at: "2026-02-30" }, { source: "manual" }, { user_id: 2 }]) {
      const response = await handleUpdateExpense(patch(changes), { id: "7" }, {
        store, authenticate: async () => demoUser,
      });
      expect(response.status).toBe(400);
    }
    expect(store.rows[0]).toEqual(original);
  });
});

describe("GET /api/expenses handler", () => {
  it("rejects unauthenticated requests with 401", async () => {
    const store = createInMemoryExpensesStore();
    const res = await handleGetExpenses(
      new Request("http://localhost/api/expenses?month=2026-12"),
      { store, authenticate: async () => null },
    );

    expect(res.status).toBe(401);
    expect((await res.json()).error.code).toBe("UNAUTHORIZED");
  });

  it("rejects missing or invalid month query with 400", async () => {
    const store = createInMemoryExpensesStore();

    const missingRes = await handleGetExpenses(
      new Request("http://localhost/api/expenses"),
      { store, authenticate: async () => demoUser },
    );
    expect(missingRes.status).toBe(400);
    expect((await missingRes.json()).error.code).toBe("VALIDATION_ERROR");

    const invalidRes = await handleGetExpenses(
      new Request("http://localhost/api/expenses?month=2026-13"),
      { store, authenticate: async () => demoUser },
    );
    expect(invalidRes.status).toBe(400);
  });

  it("returns month_total and user-scoped expenses sorted by spent_at desc, id desc", async () => {
    const store = createInMemoryExpensesStore([
      {
        id: 1,
        userId: 1,
        amount: 25000,
        category: "Ngopi",
        note: "Pagi",
        spentAt: "2026-12-10",
        source: "manual",
        createdAt: new Date("2026-12-10T01:00:00.000Z"),
      },
      {
        id: 2,
        userId: 1,
        amount: 45000,
        category: "Makan",
        note: "Siang",
        spentAt: "2026-12-13",
        source: "split_bill",
        createdAt: new Date("2026-12-13T05:00:00.000Z"),
      },
      {
        id: 3,
        userId: 2,
        amount: 999000,
        category: "Lainnya",
        note: "Punya orang lain",
        spentAt: "2026-12-13",
        source: "manual",
        createdAt: new Date("2026-12-13T06:00:00.000Z"),
      },
      {
        id: 4,
        userId: 1,
        amount: 80000,
        category: "Transport",
        note: "Bulan depan",
        spentAt: "2027-01-01",
        source: "manual",
        createdAt: new Date("2027-01-01T01:00:00.000Z"),
      },
    ]);

    const res = await handleGetExpenses(
      new Request("http://localhost/api/expenses?month=2026-12"),
      { store, authenticate: async () => demoUser },
    );

    expect(res.status).toBe(200);
    const body = await res.json();
    expect(body.month).toBe("2026-12");
    expect(body.month_total).toBe(70000);
    expect(body.items.length).toBe(2);
    expect(body.items[0]).toEqual({
      id: 2,
      amount: 45000,
      category: "Makan",
      note: "Siang",
      spent_at: "2026-12-13",
      source: "split_bill",
      created_at: "2026-12-13T05:00:00.000Z",
    });
    expect(body.items[1].id).toBe(1);
  });
});

describe("POST /api/expenses & DELETE /api/expenses/[id] handlers", () => {
  it("creates expense and returns 201 with serialized expense object", async () => {
    const store = createInMemoryExpensesStore();
    const res = await handleCreateExpense(
      new Request("http://localhost/api/expenses", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          amount: 25000,
          category: "Ngopi",
          note: "  Kopi susu  ",
          spent_at: "2026-12-13",
        }),
      }),
      { store, authenticate: async () => demoUser },
    );

    expect(res.status).toBe(201);
    expect(await res.json()).toEqual({
      id: 1,
      amount: 25000,
      category: "Ngopi",
      note: "Kopi susu",
      spent_at: "2026-12-13",
      source: "manual",
      created_at: "2026-12-13T10:00:00.000Z",
    });
    expect(store.rows[0].userId).toBe(1);
  });

  it("rejects invalid expense body with 400 and unauthenticated POST with 401", async () => {
    const store = createInMemoryExpensesStore();
    const unauthRes = await handleCreateExpense(
      new Request("http://localhost/api/expenses", {
        method: "POST",
        body: JSON.stringify({}),
      }),
      { store, authenticate: async () => null },
    );
    expect(unauthRes.status).toBe(401);

    const invalidRes = await handleCreateExpense(
      new Request("http://localhost/api/expenses", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          amount: -100,
          category: "Belanja",
          spent_at: "2026-02-30",
        }),
      }),
      { store, authenticate: async () => demoUser },
    );
    expect(invalidRes.status).toBe(400);
    expect((await invalidRes.json()).error.code).toBe("VALIDATION_ERROR");
  });

  it("enforces ownership on DELETE, returning 204 for owner, 404 for non-owner/missing, and 400 for invalid id", async () => {
    const store = createInMemoryExpensesStore([
      {
        id: 10,
        userId: 1,
        amount: 25000,
        category: "Ngopi",
        note: null,
        spentAt: "2026-12-13",
        source: "manual",
        createdAt: new Date("2026-12-13T10:00:00.000Z"),
      },
      {
        id: 11,
        userId: 2,
        amount: 50000,
        category: "Makan",
        note: "Milik user 2",
        spentAt: "2026-12-13",
        source: "manual",
        createdAt: new Date("2026-12-13T10:00:00.000Z"),
      },
    ]);

    const invalidIdRes = await handleDeleteExpense(
      new Request("http://localhost/api/expenses/abc", { method: "DELETE" }),
      { id: "abc" },
      { store, authenticate: async () => demoUser },
    );
    expect(invalidIdRes.status).toBe(400);

    const foreignRes = await handleDeleteExpense(
      new Request("http://localhost/api/expenses/11", { method: "DELETE" }),
      { id: "11" },
      { store, authenticate: async () => demoUser },
    );
    expect(foreignRes.status).toBe(404);
    expect((await foreignRes.json()).error.code).toBe("NOT_FOUND");
    expect(store.rows.length).toBe(2);

    const ownRes = await handleDeleteExpense(
      new Request("http://localhost/api/expenses/10", { method: "DELETE" }),
      { id: "10" },
      { store, authenticate: async () => demoUser },
    );
    expect(ownRes.status).toBe(204);
    expect(await ownRes.text()).toBe("");
    expect(store.rows.map((r) => r.id)).toEqual([11]);

    const alreadyGoneRes = await handleDeleteExpense(
      new Request("http://localhost/api/expenses/10", { method: "DELETE" }),
      { id: "10" },
      { store, authenticate: async () => demoUser },
    );
    expect(alreadyGoneRes.status).toBe(404);
  });
});
