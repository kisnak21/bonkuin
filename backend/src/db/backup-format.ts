import { createCipheriv, createDecipheriv, randomBytes } from "node:crypto";
import { gzipSync, gunzipSync } from "node:zlib";
import { z } from "zod";
import { isValidCalendarDate } from "../lib/validators";

export const MAX_BACKUP_ROWS = 100_000;
export const MAX_BACKUP_BYTES = 64 * 1024 * 1024;
export const MAX_ARCHIVE_BYTES = MAX_BACKUP_BYTES + 1024 * 1024;
const MAGIC = Buffer.from("BONKUIN_BACKUP_V1\n", "ascii");
const id = z.number().int().positive();
const money = z.number().int();
const timestamp = z.iso.datetime().transform((value) => new Date(value));
const rows = <T extends z.ZodType>(schema: T) => z.array(schema).max(MAX_BACKUP_ROWS);
const sequence = z.object({ lastValue: id, isCalled: z.boolean() }).strict();

export class BackupError extends Error {}

const legacyDocumentSchema = z.object({
  format: z.literal("bonkuin-app-data"),
  version: z.literal(1),
  createdAt: timestamp,
  sequences: z.object({
    users: sequence,
    apiTokens: sequence,
    expenses: sequence,
    splitBills: sequence,
    splitBillItems: sequence,
  }).strict(),
  tables: z.object({
    users: rows(z.object({
      id, name: z.string(), email: z.string(), passwordHash: z.string(), createdAt: timestamp,
    }).strict()),
    expenses: rows(z.object({
      id, userId: id, amount: money, category: z.string(), note: z.string().nullable(),
      spentAt: z.string().refine(isValidCalendarDate), source: z.string(), createdAt: timestamp,
    }).strict()),
    splitBills: rows(z.object({
      id, userId: id, title: z.string(), taxPercent: z.string().regex(/^\d+(\.\d+)?$/),
      deliveryFee: money, totalAmount: money, createdAt: timestamp,
    }).strict()),
    splitBillItems: rows(z.object({
      id, splitBillId: id, name: z.string(), price: money,
      participantsJson: z.array(z.string()), createdAt: timestamp,
    }).strict()),
    idempotencyRequests: rows(z.object({
      userId: id, operation: z.string(), key: z.string(), requestHash: z.string(),
      responseBody: z.unknown().refine((value) => value !== undefined), createdAt: timestamp,
    }).strict()),
  }).strict(),
}).strict();

const currentDocumentSchema = legacyDocumentSchema.extend({
  version: z.literal(2),
  tables: legacyDocumentSchema.shape.tables.extend({
    personalAccess: rows(z.object({
      userId: id, accessId: z.string().regex(/^[0-9a-f]{32}$/), pinHash: z.string().nullable(),
      recoveryHash: z.string().regex(/^[0-9a-f]{64}$/), createdAt: timestamp, updatedAt: timestamp,
    }).strict()),
  }).strict(),
}).strict();
const documentSchema = z.discriminatedUnion("version", [legacyDocumentSchema, currentDocumentSchema]);

export type DatabaseBackup = z.output<typeof documentSchema>;

export function parseBackupDocument(value: unknown): DatabaseBackup {
  const parsed = documentSchema.safeParse(value);
  if (!parsed.success) {
    throw new BackupError("Format/versi backup tidak valid atau data melampaui batas backup.");
  }
  return parsed.data;
}

export function encryptBackup(document: DatabaseBackup, key: Buffer): Buffer {
  const plaintext = Buffer.from(JSON.stringify(document), "utf8");
  if (plaintext.length > MAX_BACKUP_BYTES) {
    throw new BackupError("Data backup melebihi batas 64 MiB. File backup tidak dibuat.");
  }
  const iv = randomBytes(12);
  const cipher = createCipheriv("aes-256-gcm", key, iv, { authTagLength: 16 });
  cipher.setAAD(MAGIC);
  const encrypted = Buffer.concat([cipher.update(gzipSync(plaintext)), cipher.final()]);
  return Buffer.concat([MAGIC, iv, cipher.getAuthTag(), encrypted]);
}

export function decryptBackup(archive: Buffer, key: Buffer): DatabaseBackup {
  const offset = MAGIC.length;
  if (archive.length <= offset + 28 || archive.length > MAX_ARCHIVE_BYTES ||
      !archive.subarray(0, offset).equals(MAGIC)) {
    throw new BackupError("File ini bukan arsip backup Bonkuin versi 1 yang valid.");
  }
  try {
    const decipher = createDecipheriv("aes-256-gcm", key, archive.subarray(offset, offset + 12), { authTagLength: 16 });
    decipher.setAAD(MAGIC);
    decipher.setAuthTag(archive.subarray(offset + 12, offset + 28));
    const compressed = Buffer.concat([decipher.update(archive.subarray(offset + 28)), decipher.final()]);
    const plaintext = gunzipSync(compressed, { maxOutputLength: MAX_BACKUP_BYTES });
    return parseBackupDocument(JSON.parse(plaintext.toString("utf8")));
  } catch (error) {
    if (error instanceof BackupError) throw error;
    throw new BackupError("Backup tidak dapat dibuka. Periksa kunci dan keutuhan file.");
  }
}

export function backupSummary(document: DatabaseBackup) {
  return {
    version: document.version,
    createdAt: document.createdAt.toISOString(),
    rows: Object.fromEntries(Object.entries(document.tables).map(([name, values]) => [name, values.length])),
  };
}
