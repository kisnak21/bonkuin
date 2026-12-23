import { resolve } from "node:path";
import { parseArgs } from "node:util";
import { BackupError, backupSummary, decryptBackup } from "./backup-format";
import { defaultBackupKey, readBackupArchive, readBackupKey, reportBackupError } from "./backup-storage";

export async function inspectDatabaseBackup(): Promise<void> {
  const { values } = parseArgs({ options: { file: { type: "string" }, key: { type: "string" } } });
  if (!values.file) throw new BackupError("Isi --file dengan path arsip backup.");
  const key = await readBackupKey(resolve(values.key ?? process.env.BACKUP_KEY_FILE ?? defaultBackupKey));
  const document = decryptBackup(await readBackupArchive(resolve(values.file)), key);
  console.log(JSON.stringify(backupSummary(document), null, 2));
}

if (import.meta.main) inspectDatabaseBackup().catch(reportBackupError);
