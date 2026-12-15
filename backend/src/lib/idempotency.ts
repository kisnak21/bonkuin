import { createHash } from "node:crypto";
import { and, eq } from "drizzle-orm";
import { withTransactionDb, type BonkuinTransactionClient } from "@/db";
import { idempotencyRequests } from "@/db/schema";
import { jsonError, jsonOk } from "@/lib/http";

export type WriteTransaction = <T>(
  work: (tx: BonkuinTransactionClient) => Promise<T>,
) => Promise<T>;

export function readIdempotencyKey(request: Request) {
  const key = request.headers.get("Idempotency-Key");
  if (key !== null && !/^[A-Za-z0-9._:-]{1,128}$/.test(key)) {
    return {
      ok: false as const,
      response: jsonError(
        "INVALID_IDEMPOTENCY_KEY",
        "ID penyimpanan tidak valid.",
        400,
      ),
    };
  }
  return { ok: true as const, key };
}

/** Claims a key, writes the records and saves their response in one transaction. */
export async function runIdempotentWrite(
  input: { userId: number; operation: string; key: string; payload: unknown },
  write: (tx: BonkuinTransactionClient) => Promise<unknown>,
  transaction: WriteTransaction = withTransactionDb,
) {
  const requestHash = createHash("sha256")
    .update(JSON.stringify(input.payload))
    .digest("hex");
  const identity = and(
    eq(idempotencyRequests.userId, input.userId),
    eq(idempotencyRequests.operation, input.operation),
    eq(idempotencyRequests.key, input.key),
  );

  return transaction(async (tx) => {
    // PostgreSQL waits for a concurrent claim to commit or roll back before
    // resolving this unique-key conflict. The next statement sees that commit.
    const [claimed] = await tx
      .insert(idempotencyRequests)
      .values({
        userId: input.userId,
        operation: input.operation,
        key: input.key,
        requestHash,
      })
      .onConflictDoNothing()
      .returning({ key: idempotencyRequests.key });

    if (!claimed) {
      const [previous] = await tx
        .select()
        .from(idempotencyRequests)
        .where(identity);
      if (!previous || previous.responseBody === null) {
        throw new Error("Missing response for a committed idempotency key");
      }
      if (previous.requestHash !== requestHash) {
        return jsonError(
          "IDEMPOTENCY_CONFLICT",
          "ID penyimpanan sudah digunakan untuk data yang berbeda.",
          409,
        );
      }
      return jsonOk(previous.responseBody, 201);
    }

    const body = await write(tx);
    await tx
      .update(idempotencyRequests)
      .set({ responseBody: body })
      .where(identity);
    return jsonOk(body, 201);
  });
}
