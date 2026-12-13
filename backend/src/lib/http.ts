import { NextResponse } from "next/server";
import type { ZodError } from "zod";
import { sanitizeDatabaseError } from "@/db";

export interface HttpErrorEnvelope {
  error: {
    code: string;
    message: string;
    details?: unknown;
  };
}

export type ParsedJsonResult =
  | { ok: true; data: Record<string, unknown> }
  | { ok: false; response: NextResponse<HttpErrorEnvelope> };

export function jsonOk<T>(data: T, status = 200): NextResponse<T> {
  return NextResponse.json(data, { status });
}

export function jsonError(
  code: string,
  message: string,
  status: number,
  details?: unknown,
): NextResponse<HttpErrorEnvelope> {
  const error: HttpErrorEnvelope["error"] = { code, message };
  if (details !== undefined) {
    error.details = details;
  }
  return NextResponse.json({ error }, { status });
}

export function notImplemented(
  endpointLabel = "ini",
): NextResponse<HttpErrorEnvelope> {
  return jsonError(
    "NOT_IMPLEMENTED",
    `Endpoint ${endpointLabel} belum diimplementasikan.`,
    501,
  );
}

export function validationError(
  zodError: ZodError,
  fallbackMessage = "Data permintaan belum valid.",
): NextResponse<HttpErrorEnvelope> {
  const firstMessage = zodError.issues[0]?.message ?? fallbackMessage;
  return jsonError("VALIDATION_ERROR", firstMessage, 400, {
    issues: zodError.issues.map((issue) => ({
      path: issue.path.join("."),
      message: issue.message,
    })),
  });
}

export function toIsoTimestamp(value: Date | string): string {
  return value instanceof Date ? value.toISOString() : String(value);
}

export function handleApiError(
  contextLabel: string,
  error: unknown,
): NextResponse<HttpErrorEnvelope> {
  console.error(`${contextLabel} failed:`, sanitizeDatabaseError(error));
  return jsonError(
    "INTERNAL_ERROR",
    "Terjadi gangguan pada layanan. Silakan coba lagi.",
    500,
  );
}

/**
 * Safely reads a JSON request body and rejects non-object JSON payloads.
 */
export async function parseJsonBody(
  request: Request,
): Promise<ParsedJsonResult> {
  let raw: unknown;
  try {
    raw = await request.json();
  } catch {
    return {
      ok: false,
      response: jsonError(
        "INVALID_JSON",
        "Body permintaan harus berupa JSON yang valid.",
        400,
      ),
    };
  }

  if (raw === null || typeof raw !== "object" || Array.isArray(raw)) {
    return {
      ok: false,
      response: jsonError(
        "INVALID_JSON",
        "Body JSON harus berupa objek.",
        400,
      ),
    };
  }

  return { ok: true, data: raw as Record<string, unknown> };
}
