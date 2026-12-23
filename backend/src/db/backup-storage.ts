import { randomBytes } from "node:crypto";
import { mkdir, open, readFile, stat, unlink } from "node:fs/promises";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { BackupError, MAX_ARCHIVE_BYTES } from "./backup-format";

export const backupDirectory = fileURLToPath(new URL("../../../.backups/", import.meta.url));
export const defaultBackupKey = resolve(backupDirectory, "database.bonkuin-key");

export async function writeNewBackupFile(path: string, data: Buffer): Promise<void> {
  await mkdir(dirname(path), { recursive: true, mode: 0o700 });
  const file = await open(path, "wx", 0o600);
  try {
    await file.writeFile(data);
    await file.sync();
  } catch (error) {
    await file.close().catch(() => undefined);
    await unlink(path).catch(() => undefined);
    throw error;
  }
  await file.close();
}

export async function readBackupKey(path: string): Promise<Buffer> {
  const info = await stat(path);
  if (!info.isFile() || info.size > 128) throw new BackupError("File kunci backup tidak valid.");
  const text = (await readFile(path, "utf8")).trim();
  const key = Buffer.from(text, "base64");
  if (key.length !== 32 || key.toString("base64") !== text) {
    throw new BackupError("File kunci backup harus berisi kunci 32 byte dalam Base64.");
  }
  return key;
}

export async function getOrCreateBackupKey(path: string): Promise<Buffer> {
  try {
    return await readBackupKey(path);
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code !== "ENOENT") throw error;
  }
  const key = randomBytes(32);
  try {
    await writeNewBackupFile(path, Buffer.from(`${key.toString("base64")}\n`, "utf8"));
    return key;
  } catch (error) {
    if ((error as NodeJS.ErrnoException).code === "EEXIST") return readBackupKey(path);
    throw error;
  }
}

export async function readBackupArchive(path: string): Promise<Buffer> {
  const info = await stat(path);
  if (!info.isFile() || info.size > MAX_ARCHIVE_BYTES) {
    throw new BackupError("Ukuran/jenis file backup tidak didukung.");
  }
  return readFile(path);
}

export function reportBackupError(error: unknown): void {
  // Database exceptions can contain SQL parameters; never log raw exceptions.
  console.error(error instanceof BackupError ? error.message :
    "Operasi backup gagal. Periksa koneksi, skema database, argumen, dan izin file. Data/kredensial tidak dicetak.");
  process.exitCode = 1;
}
