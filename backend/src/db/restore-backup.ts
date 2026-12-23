import { resolve } from "node:path";
import { parseArgs } from "node:util";
import { databaseIdentity, restoreDatabaseBackup } from "./backup-database";
import { BackupError, backupSummary, decryptBackup } from "./backup-format";
import { defaultBackupKey, readBackupArchive, readBackupKey, reportBackupError } from "./backup-storage";

export async function restoreBackup(): Promise<void> {
  const { values } = parseArgs({ options: { file: { type: "string" }, key: { type: "string" } } });
  if (!values.file) throw new BackupError("Isi --file dengan path arsip backup.");
  const target = process.env.RESTORE_DATABASE_URL;
  if (!target) throw new BackupError("RESTORE_DATABASE_URL wajib menunjuk database pemulihan yang kosong.");
  const identity = databaseIdentity(target);
  for (const source of [process.env.DATABASE_URL, process.env.DATABASE_URL_UNPOOLED]) {
    if (source && databaseIdentity(source) === identity) {
      throw new BackupError("Pemulihan ditolak: target sama dengan database sumber yang dikonfigurasi.");
    }
  }
  const key = await readBackupKey(resolve(values.key ?? process.env.BACKUP_KEY_FILE ?? defaultBackupKey));
  const document = decryptBackup(await readBackupArchive(resolve(values.file)), key);
  await restoreDatabaseBackup(target, document);
  console.log(JSON.stringify({ restored: true, ...backupSummary(document) }, null, 2));
}

if (import.meta.main) restoreBackup().catch(reportBackupError);
