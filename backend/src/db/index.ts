import { neon, neonConfig, Pool } from "@neondatabase/serverless";
import { sql } from "drizzle-orm";
import { drizzle as drizzleHttp, type NeonHttpDatabase } from "drizzle-orm/neon-http";
import {
  drizzle as drizzleServerless,
  type NeonDatabase,
} from "drizzle-orm/neon-serverless";
import ws from "ws";
import * as schema from "./schema";

if (typeof globalThis.WebSocket === "undefined") {
  neonConfig.webSocketConstructor = ws;
}

export type BonkuinHttpDb = NeonHttpDatabase<typeof schema>;
export type BonkuinServerlessDb = NeonDatabase<typeof schema>;
export type BonkuinTransactionClient = Parameters<
  Parameters<BonkuinServerlessDb["transaction"]>[0]
>[0];

export interface PoolLike {
  on(event: string, listener: (err: unknown) => void): unknown;
  end(): Promise<void>;
}

export interface TransactionRunner<TTx> {
  transaction<T>(fn: (tx: TTx) => Promise<T>): Promise<T>;
}

const DB_URL_REGEX = /postgres(?:ql)?:\/\/\S+/gi;

export function sanitizeDatabaseError(error: unknown): string {
  const raw =
    error instanceof Error
      ? `${error.name}: ${error.message}`
      : String(error);
  return raw.replace(DB_URL_REGEX, "[REDACTED_DB_URL]");
}

function requireDatabaseUrl(): string {
  const connectionString = process.env.DATABASE_URL;
  if (!connectionString || connectionString.trim() === "") {
    throw new Error("Missing DATABASE_URL environment variable.");
  }
  return connectionString;
}

/**
 * Returns a stateless Neon HTTP Drizzle client recommended for one-shot
 * Route Handler queries on serverless hosts without holding open sockets.
 */
export function getHttpDb(): BonkuinHttpDb {
  const client = neon(requireDatabaseUrl());
  return drizzleHttp({ client, schema });
}

/**
 * Executes a callback inside a real SQL transaction on the supplied pool/db
 * while attaching an error listener and ensuring pool closure never masks
 * an earlier SQL or application error.
 */
export async function executeTransactionWithClient<TTx, T>(
  pool: PoolLike,
  db: TransactionRunner<TTx>,
  work: (tx: TTx) => Promise<T>,
  options: { sensitiveErrors?: boolean } = {},
): Promise<T> {
  pool.on("error", (err) => {
    if (options.sensitiveErrors) console.error("Neon private transaction pool error.");
    else console.error("Neon pool error:", sanitizeDatabaseError(err));
  });

  let workFailed = false;
  try {
    return await db.transaction(work);
  } catch (error) {
    workFailed = true;
    throw error;
  } finally {
    try {
      await pool.end();
    } catch (closeError) {
      if (!workFailed) {
        throw closeError;
      }
    }
  }
}

/**
 * Opens a request-scoped Neon WebSocket Pool for atomic interactive
 * SQL transactions and always closes the pool afterward.
 */
export async function withTransactionDb<T>(
  work: (tx: BonkuinTransactionClient) => Promise<T>,
  options: { sensitiveErrors?: boolean } = {},
): Promise<T> {
  const pool = new Pool({ connectionString: requireDatabaseUrl() });
  const db = drizzleServerless({ client: pool, schema });
  return executeTransactionWithClient(pool, db, work, options);
}

/**
 * Executes a minimal connectivity check against Neon Postgres via DATABASE_URL.
 */
export async function checkDatabaseConnection(): Promise<void> {
  await getHttpDb().execute(sql`SELECT 1 AS ok`);
}
