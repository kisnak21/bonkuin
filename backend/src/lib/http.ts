import { NextResponse } from "next/server";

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
