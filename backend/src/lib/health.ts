import { checkDatabaseConnection, sanitizeDatabaseError } from "@/db";
import { jsonError, jsonOk } from "@/lib/http";

export async function checkHealthResponse(
  verifyDatabase: () => Promise<void> = checkDatabaseConnection,
) {
  try {
    await verifyDatabase();
    return jsonOk({
      ok: true,
      service: "bonkuin-api",
      database: "connected",
    });
  } catch (error) {
    console.error("Health check failed:", sanitizeDatabaseError(error));
    return jsonError(
      "DB_UNAVAILABLE",
      "Koneksi database belum tersedia.",
      503,
    );
  }
}
