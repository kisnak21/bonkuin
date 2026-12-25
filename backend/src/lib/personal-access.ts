import { randomBytes } from "node:crypto";
import { z } from "zod";
import { hashToken } from "./auth";

export const accessIdSchema = z.string().regex(/^[0-9a-f]{32}$/);
export const pinSchema = z.string().regex(/^\d{6}$/, "PIN harus terdiri dari 6 angka.");
export const recoveryCodeSchema = z.string().trim().max(128)
  .transform((value) => value.replace(/[\s-]/g, "").toLowerCase())
  .pipe(z.string().regex(/^bk1[0-9a-f]{64}$/, "Kode pemulihan tidak valid."));

export function newRecoveryCode(): string {
  return `BK1-${randomBytes(32).toString("hex").toUpperCase().match(/.{8}/g)!.join("-")}`;
}

export function recoveryCodeHash(code: string): string {
  return hashToken(`bonkuin-recovery-v1:${recoveryCodeSchema.parse(code)}`);
}

export class PersonalAccessError extends Error {
  constructor(public readonly code: string, message: string, public readonly status: number) {
    super(message);
  }
}
