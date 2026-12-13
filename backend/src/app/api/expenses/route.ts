import type { NextRequest } from "next/server";
import { handleCreateExpense, handleGetExpenses } from "@/lib/expenses-handler";

export const dynamic = "force-dynamic";

export async function GET(request: NextRequest) {
  return handleGetExpenses(request);
}

export async function POST(request: NextRequest) {
  return handleCreateExpense(request);
}
