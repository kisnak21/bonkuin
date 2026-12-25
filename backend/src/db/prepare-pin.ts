import { randomBytes } from "node:crypto";
import { resolve } from "node:path";
import { parseArgs } from "node:util";
import { eq, sql } from "drizzle-orm";
import { z } from "zod";
import { newRecoveryCode, recoveryCodeHash } from "../lib/personal-access";
import { backupDirectory, writeNewBackupFile } from "./backup-storage";
import { withTransactionDb } from "./index";
import { apiTokens, personalAccess, users } from "./schema";

export async function preparePinAccess(): Promise<void> {
  const { values } = parseArgs({ options: {
    email: { type: "string" }, output: { type: "string" }, reset: { type: "boolean", default: false },
  } });
  const email = z.email().parse((values.email ?? process.env.SEED_USER_EMAIL ?? "").trim().toLowerCase());
  const connection = process.env.DATABASE_URL_UNPOOLED ?? process.env.DATABASE_URL;
  if (!connection) throw new Error("Database connection is required.");
  process.env.DATABASE_URL = connection;
  const code = newRecoveryCode();
  const file = resolve(values.output ?? resolve(backupDirectory,
    `access-${new Date().toISOString().replace(/[:.]/g, "-")}-${randomBytes(4).toString("hex")}.bonkuin-recovery`));
  // Keep this private file even if a connection closes after the commit. A lost
  // response must never remove the only copy of a newly applied recovery code.
  await writeNewBackupFile(file, Buffer.from(
    `Bonkuin - kode aktivasi/pemulihan pribadi\n\n${code}\n\nSimpan di tempat aman terpisah dari perangkat. Jangan masukkan ke Git.\n`, "utf8"));
  try {
    await withTransactionDb(async (tx) => {
      const [user] = await tx.select({ id: users.id }).from(users).where(eq(users.email, email)).limit(1);
      if (!user) throw new Error("ACCOUNT_MISSING");
      await tx.execute(sql`select id from ${users} where ${users.id} = ${user.id} for update`);
      const [existing] = await tx.select().from(personalAccess).where(eq(personalAccess.userId, user.id)).limit(1);
      if (existing && !values.reset) throw new Error("ACCESS_EXISTS");
      await tx.insert(personalAccess).values({
        userId: user.id, accessId: randomBytes(16).toString("hex"), pinHash: null, recoveryHash: recoveryCodeHash(code),
      }).onConflictDoUpdate({ target: personalAccess.userId, set: {
        accessId: randomBytes(16).toString("hex"), pinHash: null,
        recoveryHash: recoveryCodeHash(code), updatedAt: new Date(),
      } });
      if (values.reset) await tx.delete(apiTokens).where(eq(apiTokens.userId, user.id));
    }, { sensitiveErrors: true });
  } catch (error) {
    console.error(`File kandidat kode tetap disimpan di: ${file}`);
    if (error instanceof Error && error.message === "ACCESS_EXISTS") {
      throw new Error("Akses sudah disiapkan. Kode kandidat tidak diterapkan. Gunakan kode yang lama; --reset hanya untuk reset yang disengaja.");
    }
    if (error instanceof Error && error.message === "ACCOUNT_MISSING") {
      throw new Error("Akun tidak ditemukan. Tidak ada akun atau transaksi yang dibuat.");
    }
    throw new Error("Hasil persiapan akses belum dapat dipastikan. Periksa koneksi dan migrasi sebelum mencoba ulang; simpan file kandidat kode.");
  }
  console.log(`Kode aktivasi/pemulihan disimpan di: ${file}`);
  console.log("Nilai kode tidak dicetak. Buka file secara lokal dan simpan salinannya di tempat aman.");
}

if (import.meta.main) preparePinAccess().catch((error: unknown) => {
  // Only the known operational messages above are safe to print.
  const message = error instanceof Error && !error.name.startsWith("Zod") ? error.message :
    "Persiapan akses gagal. Periksa argumen, koneksi, migrasi, dan izin file.";
  const known = /^(Akses sudah|Akun tidak|Hasil persiapan)/.test(message);
  console.error(known ? message : "Persiapan akses gagal. Periksa argumen, koneksi, migrasi, dan izin file.");
  process.exitCode = 1;
});
