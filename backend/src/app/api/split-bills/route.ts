import type { NextRequest } from "next/server";
import { handleCreateSplitBill } from "@/lib/split-bills-handler";

export const dynamic = "force-dynamic";

export async function POST(request: NextRequest) {
  return handleCreateSplitBill(request);
}
