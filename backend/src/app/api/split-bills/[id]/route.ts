import type { NextRequest } from "next/server";
import { handleGetSplitBill } from "@/lib/split-bill-history-handler";

export const dynamic = "force-dynamic";

export async function GET(
  request: NextRequest,
  context: { params: Promise<{ id: string }> },
) {
  const { id } = await context.params;
  return handleGetSplitBill(request, id);
}
