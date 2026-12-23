import { neonConfig, Pool } from "@neondatabase/serverless";
import { eq } from "drizzle-orm";
import { drizzle } from "drizzle-orm/neon-serverless";
import ws from "ws";
import { hashPassword } from "../lib/auth";
import { sanitizeDatabaseError } from "./index";
import * as schema from "./schema";

if (typeof globalThis.WebSocket === "undefined") {
  neonConfig.webSocketConstructor = ws;
}

export interface SeedUserOptions {
  name?: string;
  email?: string;
  password?: string;
}

export interface SeedUserSummary {
  id: number;
  name: string;
  email: string;
}

export interface SeedUserRecord extends SeedUserSummary {
  passwordHash: string;
}

export interface SeedUserStore {
  insertIfMissing(input: {
    name: string;
    email: string;
    passwordHash: string;
  }): Promise<SeedUserSummary | null>;
  findByEmail(email: string): Promise<SeedUserSummary | null>;
}

export interface SeedUserResult {
  created: boolean;
  user: SeedUserSummary;
}

function createDrizzleSeedStore(
  db: ReturnType<typeof drizzle<typeof schema>>,
): SeedUserStore {
  return {
    async insertIfMissing(input) {
      const inserted = await db
        .insert(schema.users)
        .values(input)
        .onConflictDoNothing({ target: schema.users.email })
        .returning({
          id: schema.users.id,
          name: schema.users.name,
          email: schema.users.email,
        });
      return inserted[0] ?? null;
    },
    async findByEmail(email) {
      const rows = await db
        .select({
          id: schema.users.id,
          name: schema.users.name,
          email: schema.users.email,
        })
        .from(schema.users)
        .where(eq(schema.users.email, email))
        .limit(1);
      return rows[0] ?? null;
    },
  };
}

function toUserSummary(user: SeedUserSummary): SeedUserSummary {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
  };
}

/**
 * Inserts the initial Bonkuin user when absent, preserving existing accounts on repeat runs.
 */
export async function seedDemoUser(
  store: SeedUserStore,
  options: SeedUserOptions = {},
): Promise<SeedUserResult> {
  const name = (options.name ?? process.env.SEED_USER_NAME ?? "Kresna").trim();
  const email = (
    options.email ??
    process.env.SEED_USER_EMAIL ??
    "kresna@bonkuin.id"
  )
    .trim()
    .toLowerCase();
  const password = options.password ?? process.env.SEED_USER_PASSWORD ?? "";

  if (!name) {
    throw new Error("SEED_USER_NAME cannot be empty.");
  }
  if (!email) {
    throw new Error("SEED_USER_EMAIL cannot be empty.");
  }
  if (!password) {
    throw new Error("SEED_USER_PASSWORD cannot be empty.");
  }
  if (password.length < 12 || password.length > 256 || password.startsWith("REPLACE_")) {
    throw new Error("Seed requires a unique SEED_USER_PASSWORD of 12 to 256 characters.");
  }

  const passwordHash = await hashPassword(password);
  const inserted = await store.insertIfMissing({ name, email, passwordHash });
  if (inserted) {
    return { created: true, user: toUserSummary(inserted) };
  }

  const existing = await store.findByEmail(email);
  if (!existing) {
    throw new Error(`Failed to load seeded user for ${email}.`);
  }

  return { created: false, user: toUserSummary(existing) };
}

/**
 * CLI seed entrypoint for creating the initial Bonkuin user account in Neon Postgres.
 */
export async function runSeed(): Promise<SeedUserResult> {
  const connectionString =
    process.env.DATABASE_URL_UNPOOLED ?? process.env.DATABASE_URL;
  if (!connectionString || connectionString.trim() === "") {
    throw new Error(
      "Missing DATABASE_URL_UNPOOLED (or DATABASE_URL) environment variable.",
    );
  }

  const pool = new Pool({ connectionString });
  pool.on("error", (err: unknown) => {
    console.error("Neon seed pool error:", sanitizeDatabaseError(err));
  });

  const db = drizzle({ client: pool, schema });
  let workFailed = false;
  try {
    return await seedDemoUser(createDrizzleSeedStore(db));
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

if (import.meta.main) {
  runSeed()
    .then((result) => {
      const action = result.created ? "Created" : "Verified existing";
      console.log(
        `${action} Bonkuin demo user (id=${result.user.id}, email=${result.user.email}).`,
      );
    })
    .catch((error: unknown) => {
      console.error(
        "Failed to run Bonkuin seed:",
        sanitizeDatabaseError(error),
      );
      process.exit(1);
    });
}
