import { withTransactionDb, type BonkuinTransactionClient } from "@/db";
import {
  expenses,
  splitBillItems,
  splitBills,
  type ExpenseRow,
  type SplitBillRow,
} from "@/db/schema";
import { requireAuth, type RequestAuthenticator } from "@/lib/auth";
import {
  readIdempotencyKey,
  runIdempotentWrite,
  type WriteTransaction,
} from "@/lib/idempotency";
import {
  getJakartaDateString,
  serializeExpense,
} from "@/lib/expenses-handler";
import {
  handleApiError,
  jsonError,
  jsonOk,
  parseJsonBody,
  toIsoTimestamp,
  validationError,
} from "@/lib/http";
import { calculateSplitBill, type SplitCalcResult } from "@/lib/split-calculator";
import {
  createSplitBillSchema,
  type ExpenseCategory,
} from "@/lib/validators";

export interface SplitBillPersistInput {
  userId: number;
  title: string;
  taxPercent: string;
  deliveryFee: number;
  totalAmount: number;
  items: Array<{
    name: string;
    price: number;
    participantsJson: string[];
  }>;
  myExpense: {
    amount: number;
    category: ExpenseCategory;
    note: string;
    spentAt: string;
    source: "split_bill";
  } | null;
}

export interface SplitBillPersistResult {
  splitBill: SplitBillRow;
  savedExpense: ExpenseRow | null;
}

export type SplitBillPersistFn = (
  input: SplitBillPersistInput,
) => Promise<SplitBillPersistResult>;

export interface SplitBillsHandlerDeps {
  persist?: SplitBillPersistFn;
  authenticate?: RequestAuthenticator;
  now?: () => Date;
  transaction?: WriteTransaction;
}

export async function persistSplitBillWithTx(
  tx: BonkuinTransactionClient,
  input: SplitBillPersistInput,
): Promise<SplitBillPersistResult> {
  const [createdBill] = await tx
    .insert(splitBills)
    .values({
      userId: input.userId,
      title: input.title,
      taxPercent: input.taxPercent,
      deliveryFee: input.deliveryFee,
      totalAmount: input.totalAmount,
    })
    .returning();

  await tx.insert(splitBillItems).values(
    input.items.map((item) => ({
      splitBillId: createdBill.id,
      name: item.name,
      price: item.price,
      participantsJson: item.participantsJson,
    })),
  );

  let savedExpense: ExpenseRow | null = null;
  if (input.myExpense) {
    const [createdExpense] = await tx
      .insert(expenses)
      .values({
        userId: input.userId,
        amount: input.myExpense.amount,
        category: input.myExpense.category,
        note: input.myExpense.note,
        spentAt: input.myExpense.spentAt,
        source: input.myExpense.source,
      })
      .returning();
    savedExpense = createdExpense ?? null;
  }

  return { splitBill: createdBill, savedExpense };
}

function defaultPersistSplitBill(
  input: SplitBillPersistInput,
): Promise<SplitBillPersistResult> {
  return withTransactionDb((tx) => persistSplitBillWithTx(tx, input));
}

export function serializeSplitBillResponse(
  persisted: SplitBillPersistResult,
  calcResult: SplitCalcResult,
) {
  return {
    split_bill: {
      id: persisted.splitBill.id,
      title: persisted.splitBill.title,
      tax_percent: Number(persisted.splitBill.taxPercent),
      delivery_fee: persisted.splitBill.deliveryFee,
      items_subtotal: calcResult.itemsSubtotal,
      total_tax: calcResult.totalTax,
      total_amount: persisted.splitBill.totalAmount,
      created_at: toIsoTimestamp(persisted.splitBill.createdAt),
    },
    per_person: calcResult.perPerson.map((person) => ({
      name: person.name,
      subtotal: person.subtotal,
      tax_share: person.taxShare,
      delivery_share: person.deliveryShare,
      total: person.total,
    })),
    saved_expense: persisted.savedExpense
      ? serializeExpense(persisted.savedExpense)
      : null,
  };
}

export async function handleCreateSplitBill(
  request: Request,
  deps: SplitBillsHandlerDeps = {},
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

    const validated = createSplitBillSchema.safeParse(parsedBody.data);
    if (!validated.success) {
      return validationError(validated.error);
    }

    const data = validated.data;
    const idempotency = readIdempotencyKey(request);
    if (!idempotency.ok) return idempotency.response;
    const resolvedTitle = data.title.length > 0 ? data.title : "Split Bill";
    const normalizedItems = data.items.map((item, index) => ({
      id: item.id ?? String(index + 1),
      name: item.name.length > 0 ? item.name : `Item ${index + 1}`,
      price: item.price,
      participants: item.participants,
    }));

    const calcResult = calculateSplitBill({
      items: normalizedItems,
      taxPercent: data.tax_percent,
      deliveryFee: data.delivery_fee,
    });

    if (!calcResult.isComplete || calcResult.itemsSubtotal <= 0) {
      return jsonError(
        "VALIDATION_ERROR",
        "Lengkapi minimal 1 item beserta pesertanya terlebih dahulu.",
        400,
      );
    }

    let myExpense: SplitBillPersistInput["myExpense"] = null;
    if (data.save_my_share) {
      const myShare = calcResult.perPerson.find(
        (person) => person.name === data.my_name,
      );
      if (!myShare || myShare.total <= 0) {
        return jsonError(
          "VALIDATION_ERROR",
          "Porsi Anda Rp 0. Pilih minimal 1 item untuk porsi Anda.",
          400,
        );
      }

      myExpense = {
        amount: myShare.total,
        category: data.category,
        note: resolvedTitle,
        spentAt: data.spent_at ?? getJakartaDateString(deps.now?.() ?? new Date()),
        source: "split_bill",
      };
    }

    const input: SplitBillPersistInput = {
      userId: auth.user.id,
      title: resolvedTitle,
      taxPercent: data.tax_percent.toFixed(2),
      deliveryFee: data.delivery_fee,
      totalAmount: calcResult.grandTotal,
      items: normalizedItems.map((item) => ({
        name: item.name,
        price: item.price,
        participantsJson: item.participants,
      })),
      myExpense,
    };

    if (idempotency.key !== null) {
      // Keep retries from clients/drafts created before category selection valid.
      const { category, ...legacyPayload } = data;
      return await runIdempotentWrite(
        {
          userId: auth.user.id,
          operation: "create_split_bill",
          key: idempotency.key,
          payload: category === "Makan" ? legacyPayload : data,
        },
        async (tx) => {
          const persisted = await persistSplitBillWithTx(tx, input);
          return serializeSplitBillResponse(persisted, calcResult);
        },
        deps.transaction,
      );
    }

    const persist = deps.persist ?? defaultPersistSplitBill;
    const persisted = await persist(input);

    return jsonOk(serializeSplitBillResponse(persisted, calcResult), 201);
  } catch (error) {
    return handleApiError("POST /api/split-bills", error);
  }
}
