import { and, desc, eq, gte, lt } from "drizzle-orm";
import { NextResponse } from "next/server";
import {
  getHttpDb,
  type BonkuinHttpDb,
  type BonkuinTransactionClient,
} from "@/db";
import { expenses, type ExpenseRow } from "@/db/schema";
import { requireAuth, type RequestAuthenticator } from "@/lib/auth";
import {
  readIdempotencyKey,
  runIdempotentWrite,
  type WriteTransaction,
} from "@/lib/idempotency";
import {
  handleApiError,
  jsonError,
  jsonOk,
  parseJsonBody,
  toIsoTimestamp,
  validationError,
} from "@/lib/http";
import {
  createExpenseSchema,
  type ExpenseCategory,
  expenseIdParamSchema,
  monthQuerySchema,
  updateExpenseSchema,
  type UpdateExpenseInput,
} from "@/lib/validators";

export interface SerializedExpense {
  id: number;
  amount: number;
  category: string;
  note: string | null;
  spent_at: string;
  source: string;
  created_at: string;
}

export interface ExpensesStore {
  listByMonth(params: {
    userId: number;
    startDate: string;
    nextMonthStartDate: string;
  }): Promise<ExpenseRow[]>;
  createExpense(input: {
    userId: number;
    amount: number;
    category: ExpenseCategory;
    note: string | null;
    spentAt: string;
    source: "manual" | "split_bill";
  }): Promise<ExpenseRow>;
  deleteOwnedExpense(params: { id: number; userId: number }): Promise<boolean>;
  updateOwnedExpense(params: {
    id: number;
    userId: number;
    changes: UpdateExpenseInput;
  }): Promise<ExpenseRow | null>;
}

export interface ExpensesHandlerDeps {
  store?: ExpensesStore;
  authenticate?: RequestAuthenticator;
  transaction?: WriteTransaction;
}

export function createDrizzleExpensesStore(
  db: BonkuinHttpDb | BonkuinTransactionClient = getHttpDb(),
): ExpensesStore {
  return {
    async listByMonth({ userId, startDate, nextMonthStartDate }) {
      return db
        .select()
        .from(expenses)
        .where(
          and(
            eq(expenses.userId, userId),
            gte(expenses.spentAt, startDate),
            lt(expenses.spentAt, nextMonthStartDate),
          ),
        )
        .orderBy(desc(expenses.spentAt), desc(expenses.id));
    },
    async createExpense(input) {
      const inserted = await db
        .insert(expenses)
        .values(input)
        .returning();
      return inserted[0];
    },
    async deleteOwnedExpense({ id, userId }) {
      const deleted = await db
        .delete(expenses)
        .where(and(eq(expenses.id, id), eq(expenses.userId, userId)))
        .returning();
      return deleted.length > 0;
    },
    async updateOwnedExpense({ id, userId, changes }) {
      const [updated] = await db.update(expenses)
        .set({
          amount: changes.amount,
          category: changes.category,
          note: changes.note,
          spentAt: changes.spent_at,
        })
        .where(and(eq(expenses.id, id), eq(expenses.userId, userId)))
        .returning();
      return updated ?? null;
    },
  };
}

export function serializeExpense(row: ExpenseRow): SerializedExpense {
  return {
    id: row.id,
    amount: row.amount,
    category: row.category,
    note: row.note,
    spent_at: row.spentAt,
    source: row.source,
    created_at: toIsoTimestamp(row.createdAt),
  };
}

export function getMonthDateRange(month: string): {
  startDate: string;
  nextMonthStartDate: string;
} {
  const [yearStr, monthStr] = month.split("-");
  const year = Number(yearStr);
  const monthNumber = Number(monthStr);
  const nextYear = monthNumber === 12 ? year + 1 : year;
  const nextMonth = monthNumber === 12 ? 1 : monthNumber + 1;

  return {
    startDate: `${yearStr}-${monthStr}-01`,
    nextMonthStartDate: `${String(nextYear).padStart(4, "0")}-${String(nextMonth).padStart(2, "0")}-01`,
  };
}

export function getJakartaDateString(now: Date = new Date()): string {
  return new Intl.DateTimeFormat("en-CA", {
    timeZone: "Asia/Jakarta",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).format(now);
}

export async function handleGetExpenses(
  request: Request,
  deps: ExpensesHandlerDeps = {},
) {
  try {
    const auth = await requireAuth(request, deps.authenticate);
    if (!auth.ok) {
      return auth.response;
    }

    const monthParam = new URL(request.url).searchParams.get("month") ?? "";
    const validated = monthQuerySchema.safeParse({ month: monthParam });
    if (!validated.success) {
      return validationError(validated.error);
    }

    const store = deps.store ?? createDrizzleExpensesStore();
    const { startDate, nextMonthStartDate } = getMonthDateRange(
      validated.data.month,
    );
    const rows = await store.listByMonth({
      userId: auth.user.id,
      startDate,
      nextMonthStartDate,
    });
    const monthTotal = rows.reduce((sum, row) => sum + row.amount, 0);

    return jsonOk(
      {
        month: validated.data.month,
        month_total: monthTotal,
        items: rows.map(serializeExpense),
      },
      200,
    );
  } catch (error) {
    return handleApiError("GET /api/expenses", error);
  }
}

export async function handleCreateExpense(
  request: Request,
  deps: ExpensesHandlerDeps = {},
) {
  try {
    const auth = await requireAuth(request, deps.authenticate);
    if (!auth.ok) {
      return auth.response;
    }

    const parsedBody = await parseJsonBody(request);
    if (!parsedBody.ok) {
      return parsedBody.response;
    }

    const validated = createExpenseSchema.safeParse(parsedBody.data);
    if (!validated.success) {
      return validationError(validated.error);
    }

    const idempotency = readIdempotencyKey(request);
    if (!idempotency.ok) return idempotency.response;

    const input = {
      userId: auth.user.id,
      amount: validated.data.amount,
      category: validated.data.category,
      note: validated.data.note,
      spentAt: validated.data.spent_at,
      source: "manual" as const,
    };

    if (idempotency.key !== null) {
      return await runIdempotentWrite(
        {
          userId: auth.user.id,
          operation: "create_expense",
          key: idempotency.key,
          payload: validated.data,
        },
        async (tx) => {
          const created = await createDrizzleExpensesStore(tx).createExpense(input);
          return serializeExpense(created);
        },
        deps.transaction,
      );
    }

    const store = deps.store ?? createDrizzleExpensesStore();
    const created = await store.createExpense(input);

    return jsonOk(serializeExpense(created), 201);
  } catch (error) {
    return handleApiError("POST /api/expenses", error);
  }
}

export async function handleUpdateExpense(
  request: Request,
  rawParams: { id: string },
  deps: ExpensesHandlerDeps = {},
) {
  try {
    const auth = await requireAuth(request, deps.authenticate);
    if (!auth.ok) return auth.response;

    const params = expenseIdParamSchema.safeParse(rawParams);
    if (!params.success) return validationError(params.error);
    const body = await parseJsonBody(request);
    if (!body.ok) return body.response;
    const changes = updateExpenseSchema.safeParse(body.data);
    if (!changes.success) return validationError(changes.error);

    const store = deps.store ?? createDrizzleExpensesStore();
    const updated = await store.updateOwnedExpense({
      id: params.data.id,
      userId: auth.user.id,
      changes: changes.data,
    });
    if (!updated) {
      return jsonError("NOT_FOUND", "Pengeluaran tidak ditemukan.", 404);
    }
    return jsonOk(serializeExpense(updated));
  } catch (error) {
    return handleApiError("PATCH /api/expenses/[id]", error);
  }
}

export async function handleDeleteExpense(
  request: Request,
  rawParams: { id: string },
  deps: ExpensesHandlerDeps = {},
) {
  try {
    const auth = await requireAuth(request, deps.authenticate);
    if (!auth.ok) {
      return auth.response;
    }

    const validatedParams = expenseIdParamSchema.safeParse(rawParams);
    if (!validatedParams.success) {
      return validationError(validatedParams.error);
    }

    const store = deps.store ?? createDrizzleExpensesStore();
    const deleted = await store.deleteOwnedExpense({
      id: validatedParams.data.id,
      userId: auth.user.id,
    });

    if (!deleted) {
      return jsonError(
        "NOT_FOUND",
        "Pengeluaran tidak ditemukan.",
        404,
      );
    }

    return new NextResponse(null, { status: 204 });
  } catch (error) {
    return handleApiError("DELETE /api/expenses/[id]", error);
  }
}
