import { describe, expect, it } from "bun:test";
import type {
  ExpenseRow,
  SplitBillItemRow,
  SplitBillRow,
} from "../src/db/schema";
import type { AuthUser } from "../src/lib/auth";
import {
  handleCreateSplitBill,
  type SplitBillPersistInput,
  type SplitBillPersistResult,
} from "../src/lib/split-bills-handler";

const demoUser: AuthUser = {
  id: 1,
  name: "Kresna",
  email: "kresna@bonkuin.id",
};

function createTransactionalMemoryStore(options?: { failOnExpense?: boolean }) {
  const splitBills: SplitBillRow[] = [];
  const splitBillItems: SplitBillItemRow[] = [];
  const expenses: ExpenseRow[] = [];

  return {
    splitBills,
    splitBillItems,
    expenses,
    async persist(input: SplitBillPersistInput): Promise<SplitBillPersistResult> {
      const billSnapshot = [...splitBills];
      const itemSnapshot = [...splitBillItems];
      const expenseSnapshot = [...expenses];

      try {
        const createdBill: SplitBillRow = {
          id: splitBills.length + 1,
          userId: input.userId,
          title: input.title,
          taxPercent: input.taxPercent,
          deliveryFee: input.deliveryFee,
          totalAmount: input.totalAmount,
          createdAt: new Date("2026-12-13T12:00:00.000Z"),
        };
        splitBills.push(createdBill);

        for (const item of input.items) {
          splitBillItems.push({
            id: splitBillItems.length + 1,
            splitBillId: createdBill.id,
            name: item.name,
            price: item.price,
            participantsJson: item.participantsJson,
            createdAt: new Date("2026-12-13T12:00:00.000Z"),
          });
        }

        let savedExpense: ExpenseRow | null = null;
        if (input.myExpense) {
          if (options?.failOnExpense) {
            throw new Error("Simulated expense insert error");
          }
          savedExpense = {
            id: expenses.length + 1,
            userId: input.userId,
            amount: input.myExpense.amount,
            category: input.myExpense.category,
            note: input.myExpense.note,
            spentAt: input.myExpense.spentAt,
            source: input.myExpense.source,
            createdAt: new Date("2026-12-13T12:00:00.000Z"),
          };
          expenses.push(savedExpense);
        }

        return { splitBill: createdBill, savedExpense };
      } catch (error) {
        splitBills.splice(0, splitBills.length, ...billSnapshot);
        splitBillItems.splice(0, splitBillItems.length, ...itemSnapshot);
        expenses.splice(0, expenses.length, ...expenseSnapshot);
        throw error;
      }
    },
  };
}

describe("handleCreateSplitBill", () => {
  it("returns 401 UNAUTHORIZED when Bearer auth fails", async () => {
    const store = createTransactionalMemoryStore();
    const res = await handleCreateSplitBill(
      new Request("http://localhost/api/split-bills", {
        method: "POST",
        body: JSON.stringify({}),
      }),
      { persist: store.persist, authenticate: async () => null },
    );

    expect(res.status).toBe(401);
    expect((await res.json()).error.code).toBe("UNAUTHORIZED");
  });

  it("saves split bill, items, and personal expense with snake_case contract and default fallbacks", async () => {
    const store = createTransactionalMemoryStore();
    // 2026-12-13T20:00:00Z is 2026-12-14 in Asia/Jakarta (UTC+7).
    const jakartaNextDayNow = new Date("2026-12-13T20:00:00.000Z");

    const res = await handleCreateSplitBill(
      new Request("http://localhost/api/split-bills", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          title: "",
          tax_percent: 10,
          delivery_fee: 12000,
          my_name: "Aku",
          save_my_share: true,
          items: [
            {
              name: "",
              price: 30000,
              participants: ["Aku", "Budi"],
            },
          ],
        }),
      }),
      {
        persist: store.persist,
        authenticate: async () => demoUser,
        now: () => jakartaNextDayNow,
      },
    );

    expect(res.status).toBe(201);
    const body = await res.json();
    expect(body).toEqual({
      split_bill: {
        id: 1,
        title: "Split Bill",
        tax_percent: 10,
        delivery_fee: 12000,
        items_subtotal: 30000,
        total_tax: 3000,
        total_amount: 45000,
        created_at: "2026-12-13T12:00:00.000Z",
      },
      per_person: [
        {
          name: "Aku",
          subtotal: 15000,
          tax_share: 1500,
          delivery_share: 6000,
          total: 22500,
        },
        {
          name: "Budi",
          subtotal: 15000,
          tax_share: 1500,
          delivery_share: 6000,
          total: 22500,
        },
      ],
      saved_expense: {
        id: 1,
        amount: 22500,
        category: "Makan",
        note: "Split Bill",
        spent_at: "2026-12-14",
        source: "split_bill",
        created_at: "2026-12-13T12:00:00.000Z",
      },
    });

    expect(store.splitBills.length).toBe(1);
    expect(store.splitBillItems.length).toBe(1);
    expect(store.splitBillItems[0].name).toBe("Item 1");
    expect(store.expenses.length).toBe(1);
    expect(store.expenses[0].source).toBe("split_bill");
  });

  it("saves split bill without creating an expense when save_my_share is false", async () => {
    const store = createTransactionalMemoryStore();

    const res = await handleCreateSplitBill(
      new Request("http://localhost/api/split-bills", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          title: "Kopi kantor",
          tax_percent: 0,
          delivery_fee: 0,
          my_name: "Aku",
          save_my_share: false,
          items: [
            {
              name: "Latte Budi",
              price: 28000,
              participants: ["Budi"],
            },
          ],
        }),
      }),
      { persist: store.persist, authenticate: async () => demoUser },
    );

    expect(res.status).toBe(201);
    const body = await res.json();
    expect(body.split_bill.title).toBe("Kopi kantor");
    expect(body.saved_expense).toBeNull();
    expect(store.splitBills.length).toBe(1);
    expect(store.splitBillItems.length).toBe(1);
    expect(store.expenses.length).toBe(0);
  });

  it("rejects save_my_share true when my_name share total is 0 before starting transaction", async () => {
    let persistCalled = false;
    const store = createTransactionalMemoryStore();

    const res = await handleCreateSplitBill(
      new Request("http://localhost/api/split-bills", {
        method: "POST",
        headers: { "content-type": "application/json" },
        body: JSON.stringify({
          title: "Traktir teman",
          tax_percent: 0,
          delivery_fee: 0,
          my_name: "Aku",
          save_my_share: true,
          spent_at: "2026-12-13",
          items: [
            {
              name: "Mie",
              price: 25000,
              participants: ["Budi"],
            },
          ],
        }),
      }),
      {
        persist: async (input) => {
          persistCalled = true;
          return store.persist(input);
        },
        authenticate: async () => demoUser,
      },
    );

    expect(res.status).toBe(400);
    expect((await res.json()).error.code).toBe("VALIDATION_ERROR");
    expect(persistCalled).toBe(false);
  });

  it("returns 500 without leaving partial data when transaction throws", async () => {
    const store = createTransactionalMemoryStore({ failOnExpense: true });
    const origError = console.error;
    console.error = () => {};

    try {
      const res = await handleCreateSplitBill(
        new Request("http://localhost/api/split-bills", {
          method: "POST",
          headers: { "content-type": "application/json" },
          body: JSON.stringify({
            title: "Makan malam",
            tax_percent: 10,
            delivery_fee: 5000,
            my_name: "Aku",
            save_my_share: true,
            spent_at: "2026-12-13",
            items: [
              { name: "Ramen", price: 50000, participants: ["Aku", "Budi"] },
            ],
          }),
        }),
        { persist: store.persist, authenticate: async () => demoUser },
      );

      expect(res.status).toBe(500);
      expect((await res.json()).error.code).toBe("INTERNAL_ERROR");
      expect(store.splitBills.length).toBe(0);
      expect(store.splitBillItems.length).toBe(0);
      expect(store.expenses.length).toBe(0);
    } finally {
      console.error = origError;
    }
  });
});
