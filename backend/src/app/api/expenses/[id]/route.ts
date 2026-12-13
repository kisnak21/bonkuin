import type { NextRequest } from "next/server";
import { handleDeleteExpense } from "@/lib/expenses-handler";

export const dynamic = "force-dynamic";

export async function DELETE(
  request: NextRequest,
  context: { params: Promise<{ id: string }> },
) {
  const params = await context.params;
  return handleDeleteExpense(request, params);
}
