import { eq } from "drizzle-orm";
import { NextResponse } from "next/server";
import { getHttpDb } from "@/db";
import { apiTokens } from "@/db/schema";
import { extractBearerToken, hashToken } from "@/lib/auth";
import { handleApiError, jsonError } from "@/lib/http";

export async function handleLogout(request: Request) {
  try {
    const token = extractBearerToken(request);
    if (!token) {
      return jsonError("UNAUTHORIZED", "Token sesi wajib disertakan.", 401);
    }
    // Idempotent revocation also accepts an already expired or deleted token.
    await getHttpDb()
      .delete(apiTokens)
      .where(eq(apiTokens.tokenHash, hashToken(token)));
    return new NextResponse(null, {
      status: 204,
      headers: { "Cache-Control": "no-store" },
    });
  } catch (error) {
    return handleApiError("POST /api/logout", error);
  }
}
