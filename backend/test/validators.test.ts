import { describe, expect, it } from "bun:test";
import {
  jsonError,
  jsonOk,
  notImplemented,
  parseJsonBody,
} from "../src/lib/http";
import {
  createExpenseSchema,
  createSplitBillSchema,
  expenseIdParamSchema,
  isValidCalendarDate,
  loginSchema,
  monthQuerySchema,
} from "../src/lib/validators";

describe("calendar & basic PRD validators", () => {
  it("validates real calendar dates and rejects impossible dates", () => {
    expect(isValidCalendarDate("2026-12-13")).toBe(true);
    expect(isValidCalendarDate("2024-02-29")).toBe(true);
    expect(isValidCalendarDate("2025-02-29")).toBe(false);
    expect(isValidCalendarDate("2026-02-30")).toBe(false);
    expect(isValidCalendarDate("2026-04-31")).toBe(false);
    expect(isValidCalendarDate("2026-13-01")).toBe(false);
    expect(isValidCalendarDate("13-12-2026")).toBe(false);
  });

  it("validates and normalizes login credentials", () => {
    const valid = loginSchema.safeParse({
      email: "  Kresna@Bonkuin.id ",
      password: "secret",
    });
    expect(valid.success).toBe(true);
    if (valid.success) {
      expect(valid.data.email).toBe("kresna@bonkuin.id");
    }

    expect(
      loginSchema.safeParse({ email: "not-an-email", password: "secret" })
        .success,
    ).toBe(false);
    expect(
      loginSchema.safeParse({ email: "a@b.co", password: "" }).success,
    ).toBe(false);
    expect(
      loginSchema.safeParse({ email: "a@b.co", password: "a".repeat(257) })
        .success,
    ).toBe(false);
  });

  it("validates month query YYYY-MM strictly", () => {
    expect(monthQuerySchema.safeParse({ month: "2026-12" }).success).toBe(true);
    expect(monthQuerySchema.safeParse({ month: "2026-01" }).success).toBe(true);
    expect(monthQuerySchema.safeParse({ month: "2026-00" }).success).toBe(
      false,
    );
    expect(monthQuerySchema.safeParse({ month: "2026-13" }).success).toBe(
      false,
    );
    expect(monthQuerySchema.safeParse({ month: "2026-2" }).success).toBe(false);
  });

  it("validates expense payload and expense id parameter", () => {
    const validExpense = createExpenseSchema.safeParse({
      amount: 25000,
      category: "Ngopi",
      note: "  Kopi susu  ",
      spent_at: "2026-12-13",
    });
    expect(validExpense.success).toBe(true);
    if (validExpense.success) {
      expect(validExpense.data.note).toBe("Kopi susu");
    }

    const blankNote = createExpenseSchema.safeParse({
      amount: 12000,
      category: "Makan",
      note: "   ",
      spent_at: "2026-12-13",
    });
    expect(blankNote.success).toBe(true);
    if (blankNote.success) {
      expect(blankNote.data.note).toBeNull();
    }

    expect(
      createExpenseSchema.safeParse({
        amount: 0,
        category: "Ngopi",
        spent_at: "2026-12-13",
      }).success,
    ).toBe(false);
    expect(
      createExpenseSchema.safeParse({
        amount: 10000,
        category: "Belanja",
        spent_at: "2026-12-13",
      }).success,
    ).toBe(false);
    expect(
      createExpenseSchema.safeParse({
        amount: 10000,
        category: "Makan",
        spent_at: "2026-02-30",
      }).success,
    ).toBe(false);
    expect(
      createExpenseSchema.safeParse({
        amount: 10000,
        category: "Makan",
        note: "a".repeat(81),
        spent_at: "2026-12-13",
      }).success,
    ).toBe(false);

    const validId = expenseIdParamSchema.safeParse({ id: "42" });
    expect(validId.success).toBe(true);
    if (validId.success) {
      expect(validId.data.id).toBe(42);
    }
    expect(expenseIdParamSchema.safeParse({ id: "0" }).success).toBe(false);
    expect(expenseIdParamSchema.safeParse({ id: "-5" }).success).toBe(false);
    expect(expenseIdParamSchema.safeParse({ id: "abc" }).success).toBe(false);
  });
});

describe("createSplitBillSchema Flutter + PRD parity", () => {
  it("accepts blank title, blank item names, optional/blank item id, and normalizes participants", () => {
    const parsed = createSplitBillSchema.safeParse({
      title: "",
      tax_percent: 10,
      delivery_fee: 12000,
      my_name: "Aku",
      save_my_share: true,
      spent_at: "2026-12-13",
      items: [
        {
          id: "1",
          name: "",
          price: 30000,
          participants: ["  Aku ", " ", "Aku", "Budi"],
        },
        {
          id: "",
          name: "Es teh",
          price: 0,
          participants: [],
        },
      ],
    });
    expect(parsed.success).toBe(true);
    if (parsed.success) {
      expect(parsed.data.items[0].participants).toEqual(["Aku", "Budi"]);
      expect(parsed.data.items[1].id).toBeUndefined();
    }

    const withoutSpentAt = createSplitBillSchema.safeParse({
      my_name: "Aku",
      items: [
        {
          name: "Ayam",
          price: 30000,
          participants: ["Aku"],
        },
      ],
    });
    expect(withoutSpentAt.success).toBe(true);
  });

  it("rejects impossible spent_at, all zero-price items, empty participants on priced items, and invalid tax", () => {
    expect(
      createSplitBillSchema.safeParse({
        my_name: "Aku",
        spent_at: "2026-02-30",
        items: [{ name: "Kopi", price: 20000, participants: ["Aku"] }],
      }).success,
    ).toBe(false);

    expect(
      createSplitBillSchema.safeParse({
        my_name: "Aku",
        items: [{ name: "Gratis", price: 0, participants: ["Aku"] }],
      }).success,
    ).toBe(false);

    expect(
      createSplitBillSchema.safeParse({
        my_name: "Aku",
        items: [{ name: "Kopi", price: 20000, participants: ["   "] }],
      }).success,
    ).toBe(false);

    expect(
      createSplitBillSchema.safeParse({
        my_name: "Aku",
        tax_percent: 101,
        items: [{ name: "Kopi", price: 20000, participants: ["Aku"] }],
      }).success,
    ).toBe(false);

    expect(
      createSplitBillSchema.safeParse({
        my_name: "   ",
        items: [{ name: "Kopi", price: 20000, participants: ["Aku"] }],
      }).success,
    ).toBe(false);

    expect(
      createSplitBillSchema.safeParse({
        my_name: "Aku",
        items: [],
      }).success,
    ).toBe(false);

    expect(
      createSplitBillSchema.safeParse({
        my_name: "Aku",
        tax_percent: Number.NaN,
        items: [{ name: "Kopi", price: 20000, participants: ["Aku"] }],
      }).success,
    ).toBe(false);

    expect(
      createSplitBillSchema.safeParse({
        my_name: "Aku",
        tax_percent: Number.POSITIVE_INFINITY,
        items: [{ name: "Kopi", price: 20000, participants: ["Aku"] }],
      }).success,
    ).toBe(false);

    expect(
      createSplitBillSchema.safeParse({
        title: "a".repeat(121),
        my_name: "Aku",
        items: [{ name: "Kopi", price: 20000, participants: ["Aku"] }],
      }).success,
    ).toBe(false);
  });
});

describe("http response & safe JSON parser helpers", () => {
  it("formats success, error, and 501 envelopes consistently", async () => {
    const okRes = jsonOk({ ok: true }, 201);
    expect(okRes.status).toBe(201);
    expect(await okRes.json()).toEqual({ ok: true });

    const errRes = jsonError("BAD_INPUT", "Input tidak valid.", 400, {
      field: "amount",
    });
    expect(errRes.status).toBe(400);
    expect(await errRes.json()).toEqual({
      error: {
        code: "BAD_INPUT",
        message: "Input tidak valid.",
        details: { field: "amount" },
      },
    });

    const stubRes = notImplemented("POST /api/login");
    expect(stubRes.status).toBe(501);
    expect(await stubRes.json()).toEqual({
      error: {
        code: "NOT_IMPLEMENTED",
        message: "Endpoint POST /api/login belum diimplementasikan.",
      },
    });
  });

  it("parses JSON object bodies safely and rejects malformed or non-object payloads", async () => {
    const validReq = new Request("http://localhost/api/test", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ amount: 15000 }),
    });
    const okParsed = await parseJsonBody(validReq);
    expect(okParsed.ok).toBe(true);
    if (okParsed.ok) {
      expect(okParsed.data).toEqual({ amount: 15000 });
    }

    const malformedReq = new Request("http://localhost/api/test", {
      method: "POST",
      body: "{bad-json",
    });
    const malformedRes = await parseJsonBody(malformedReq);
    expect(malformedRes.ok).toBe(false);
    if (!malformedRes.ok) {
      expect(malformedRes.response.status).toBe(400);
    }

    const primitiveReq = new Request("http://localhost/api/test", {
      method: "POST",
      body: JSON.stringify(["array-not-object"]),
    });
    const primitiveRes = await parseJsonBody(primitiveReq);
    expect(primitiveRes.ok).toBe(false);
    if (!primitiveRes.ok) {
      expect(primitiveRes.response.status).toBe(400);
    }

    for (const badBody of ["", JSON.stringify(null), JSON.stringify("hello"), JSON.stringify(123)]) {
      const badReq = new Request("http://localhost/api/test", {
        method: "POST",
        body: badBody,
      });
      const res = await parseJsonBody(badReq);
      expect(res.ok).toBe(false);
      if (!res.ok) {
        expect(res.response.status).toBe(400);
      }
    }
  });
});
