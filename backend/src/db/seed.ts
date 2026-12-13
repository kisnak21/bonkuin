import { neonConfig, Pool } from "@neondatabase/serverless";
import { drizzle } from "drizzle-orm/neon-serverless";
import ws from "ws";
import * as schema from "./schema";

if (typeof globalThis.WebSocket === "undefined") {
  neonConfig.webSocketConstructor = ws;
}

/**
 * Seed entrypoint for creating the initial Bonkuin user account.
 * Implementation of scrypt hashing and upsert logic lands in the Stage 2 API phase.
 */
export async function runSeed(): Promise<void> {
  const connectionString =
    process.env.DATABASE_URL_UNPOOLED ?? process.env.DATABASE_URL;
  if (!connectionString || connectionString.trim() === "") {
    throw new Error(
      "Missing DATABASE_URL_UNPOOLED (or DATABASE_URL) environment variable.",
    );
  }

  const pool = new Pool({ connectionString });
  const db = drizzle({ client: pool, schema });
  try {
    void db;
    throw new Error("Seed user logic is not implemented in scaffold phase.");
  } finally {
    await pool.end();
  }
}

if (import.meta.main) {
  runSeed().catch((error: unknown) => {
    console.error("Failed to run Bonkuin seed:", error);
    process.exit(1);
  });
}
