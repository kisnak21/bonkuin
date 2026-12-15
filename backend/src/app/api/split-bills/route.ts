import type { NextRequest } from "next/server";
import { handleCreateSplitBill } from "@/lib/split-bills-handler";
import { handleListSplitBills } from "@/lib/split-bill-history-handler";

export const dynamic = "force-dynamic";

export async function GET(request: NextRequest) {
  return handleListSplitBills(request);
}

export async function POST(request: NextRequest) {
  return handleCreateSplitBill(request);
}
