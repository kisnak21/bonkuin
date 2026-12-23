import { randomBytes } from "node:crypto";
import { resolve } from "node:path";
import { parseArgs } from "node:util";
import { readDatabaseBackup } from "./backup-database";
import { BackupError, backupSummary, encryptBackup } from "./backup-format";
import { backupDirectory, defaultBackupKey, getOrCreateBackupKey, reportBackupError, writeNewBackupFile } from "./backup-storage";

export async function createDatabaseBackup(): Promise<void> {
  const { values } = parseArgs({ options: { output: { type: "string" }, key: { type: "string" } } });
  const source = process.env.DATABASE_URL_UNPOOLED ?? process.env.DATABASE_URL;
  if (!source) throw new BackupError("DATABASE_URL_UNPOOLED atau DATABASE_URL wajib diisi.");
  const keyPath = resolve(values.key ?? process.env.BACKUP_KEY_FILE ?? defaultBackupKey);
  const key = await getOrCreateBackupKey(keyPath);
  const document = await readDatabaseBackup(source);
  const stamp = document.createdAt.toISOString().replace(/[:.]/g, "-");
  const file = resolve(values.output ?? resolve(backupDirectory, `bonkuin-${stamp}-${randomBytes(4).toString("hex")}.bonkuin-backup`));
  if (file === keyPath) throw new BackupError("File backup dan file kunci harus berbeda.");
  await writeNewBackupFile(file, encryptBackup(document, key));
  console.log(JSON.stringify({ file, keyFile: keyPath, ...backupSummary(document) }, null, 2));
}

if (import.meta.main) createDatabaseBackup().catch(reportBackupError);
