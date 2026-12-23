import { eq } from "drizzle-orm";
import { withTransactionDb, sanitizeDatabaseError } from "./index";
import { users, apiTokens } from "./schema";
import { hashPassword } from "../lib/auth";
import { loginSchema } from "../lib/validators";

/** Explicit CLI operation: replace the personal password and revoke all sessions. */
export async function rotatePersonalPassword(): Promise<void> {
  const parsed = loginSchema.safeParse({
    email: process.env.SEED_USER_EMAIL,
    password: process.env.SEED_USER_PASSWORD,
  });
  if (!parsed.success || parsed.data.password.length < 12 ||
      parsed.data.password.startsWith("REPLACE_")) {
    throw new Error("Set SEED_USER_EMAIL and a unique SEED_USER_PASSWORD of at least 12 characters.");
  }
  const passwordHash = await hashPassword(parsed.data.password);
  await withTransactionDb(async (tx) => {
    const [user] = await tx.update(users).set({ passwordHash })
      .where(eq(users.email, parsed.data.email)).returning({ id: users.id });
    if (!user) throw new Error("Personal account was not found. No password was changed.");
    await tx.delete(apiTokens).where(eq(apiTokens.userId, user.id));
  });
}

if (import.meta.main) {
  rotatePersonalPassword().then(() => {
    console.log("Personal password updated and existing sessions revoked.");
  }).catch((error: unknown) => {
    console.error("Password rotation failed:", sanitizeDatabaseError(error));
    process.exitCode = 1;
  });
}
