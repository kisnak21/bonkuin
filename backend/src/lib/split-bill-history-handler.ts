import { and, asc, desc, eq, lt } from "drizzle-orm";
import { getHttpDb, type BonkuinHttpDb } from "@/db";
import {
  splitBills,
  splitBillItems,
  type SplitBillRow,
  type SplitBillItemRow,
} from "@/db/schema";
import { requireAuth, type RequestAuthenticator } from "@/lib/auth";
import {
  handleApiError,
  jsonError,
  jsonOk,
  toIsoTimestamp,
  validationError,
} from "@/lib/http";
import { serializeSplitBillResponse } from "@/lib/split-bills-handler";
import { calculateSplitBill } from "@/lib/split-calculator";
import {
  splitBillHistoryQuerySchema,
  splitBillIdParamSchema,
} from "@/lib/validators";

export interface SplitBillHistoryStore {
  listOwned(
    userId: number,
    limit: number,
    beforeId?: number,
  ): Promise<SplitBillRow[]>;
  findOwned(id: number, userId: number): Promise<{
    bill: SplitBillRow;
    items: SplitBillItemRow[];
  } | null>;
}

interface HistoryDeps {
  authenticate?: RequestAuthenticator;
  store?: SplitBillHistoryStore;
}

export function createSplitBillHistoryStore(
  db: BonkuinHttpDb = getHttpDb(),
): SplitBillHistoryStore {
  return {
    async listOwned(userId, limit, beforeId) {
      return db
        .select()
        .from(splitBills)
        .where(and(
          eq(splitBills.userId, userId),
          beforeId === undefined ? undefined : lt(splitBills.id, beforeId),
        ))
        .orderBy(desc(splitBills.id))
        .limit(limit);
    },
    async findOwned(id, userId) {
      const rows = await db
        .select({ bill: splitBills, item: splitBillItems })
        .from(splitBills)
        .leftJoin(splitBillItems, eq(splitBillItems.splitBillId, splitBills.id))
        .where(and(eq(splitBills.id, id), eq(splitBills.userId, userId)))
        .orderBy(asc(splitBillItems.id));
      if (rows.length === 0) return null;
      return {
        bill: rows[0].bill,
        items: rows.flatMap((row) => (row.item ? [row.item] : [])),
      };
    },
  };
}

export async function handleListSplitBills(
  request: Request,
  deps: HistoryDeps = {},
) {
  try {
    const auth = await requireAuth(request, deps.authenticate);
    if (!auth.ok) return auth.response;
    const query = new URL(request.url).searchParams;
    const validated = splitBillHistoryQuerySchema.safeParse({
      before_id: query.get("before_id") ?? undefined,
      limit: query.get("limit") ?? undefined,
    });
    if (!validated.success) return validationError(validated.error);
    const { limit, before_id: beforeId } = validated.data;
    const store = deps.store ?? createSplitBillHistoryStore();
    const rows = await store.listOwned(auth.user.id, limit + 1, beforeId);
    const page = rows.slice(0, limit);
    return jsonOk({
      items: page.map((bill) => ({
        id: bill.id,
        title: bill.title,
        tax_percent: Number(bill.taxPercent),
        delivery_fee: bill.deliveryFee,
        total_amount: bill.totalAmount,
        created_at: toIsoTimestamp(bill.createdAt),
      })),
      next_before_id: rows.length > limit ? page[page.length - 1].id : null,
    });
  } catch (error) {
    return handleApiError("GET /api/split-bills", error);
  }
}

export async function handleGetSplitBill(
  request: Request,
  id: string,
  deps: HistoryDeps = {},
) {
  try {
    const auth = await requireAuth(request, deps.authenticate);
    if (!auth.ok) return auth.response;
    const validated = splitBillIdParamSchema.safeParse({ id });
    if (!validated.success) return validationError(validated.error);
    const store = deps.store ?? createSplitBillHistoryStore();
    const record = await store.findOwned(validated.data.id, auth.user.id);
    if (!record) return jsonError("NOT_FOUND", "Tagihan tidak ditemukan.", 404);
    const { bill, items } = record;
    const calcItems = items.map((item) => ({
      id: String(item.id),
      name: item.name,
      price: item.price,
      participants: item.participantsJson,
    }));
    const subtotal = items.reduce((sum, item) => sum + item.price, 0);
    // The stored percentage has two decimals. Recover the actual tax from the
    // persisted total so older bills retain their original Rupiah allocation.
    const tax = bill.totalAmount - subtotal - bill.deliveryFee;
    if (subtotal <= 0 || tax < 0) {
      return jsonError(
        "DETAIL_UNAVAILABLE",
        "Rincian tagihan ini belum dapat ditampilkan.",
        422,
      );
    }
    const result = calculateSplitBill({
      items: calcItems,
      taxPercent: (tax * 100) / subtotal,
      deliveryFee: bill.deliveryFee,
    });
    if (!result.isComplete || result.grandTotal !== bill.totalAmount) {
      return jsonError(
        "DETAIL_UNAVAILABLE",
        "Rincian tagihan ini belum dapat ditampilkan.",
        422,
      );
    }
    return jsonOk({
      ...serializeSplitBillResponse({ splitBill: bill, savedExpense: null }, result),
      items: calcItems,
    });
  } catch (error) {
    return handleApiError("GET /api/split-bills/[id]", error);
  }
}
