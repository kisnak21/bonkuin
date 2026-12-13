import type { NextRequest } from "next/server";
import { handleLogin } from "@/lib/login-handler";

export const dynamic = "force-dynamic";

export async function POST(request: NextRequest) {
  return handleLogin(request);
}
