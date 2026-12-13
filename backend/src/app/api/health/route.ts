import { checkHealthResponse } from "@/lib/health";

export const dynamic = "force-dynamic";

export async function GET() {
  return checkHealthResponse();
}
