import { type NextRequest } from "next/server";
import { notImplemented } from "@/lib/http";

export const dynamic = "force-dynamic";

export async function DELETE(
  request: NextRequest,
  context: { params: Promise<{ id: string }> },
) {
  void request;
  await context.params;
  return notImplemented("DELETE /api/expenses/[id]");
}
