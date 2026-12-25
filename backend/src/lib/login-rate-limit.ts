import { createHash } from "node:crypto";
import { isIP } from "node:net";
import { sql } from "drizzle-orm";
import { getHttpDb } from "@/db";
import { loginRateLimits } from "@/db/schema";

export type LoginRateLimiter = (request: Request, email: string) => Promise<number | null>;

// Atomic database counters survive cold starts and concurrent Vercel instances.
export async function checkAuthRateLimit(
  request: Request,
  identity: string,
  limits: { account: number; ip: number; scope?: string } = { account: 10, ip: 30 },
): Promise<number | null> {
  const db = getHttpDb();
  // Vercel overwrites this header. Other hosts share a bucket until a trusted
  // proxy is configured; arbitrary client-supplied IP headers are never trusted.
  const forwarded = process.env.VERCEL === "1"
    ? request.headers.get("x-forwarded-for")?.split(",")[0].trim()
    : undefined;
  const address = forwarded && isIP(forwarded) ? forwarded : "shared";
  const scope = limits.scope ? `${limits.scope}:` : "";
  const buckets = [
    { identity: `${scope}ip:${address}`, limit: limits.ip },
    { identity: `${scope}account:${identity}`, limit: limits.account },
  ];
  for (const bucket of buckets) {
    const key = createHash("sha256").update(bucket.identity).digest("hex");
    const [counter] = await db.insert(loginRateLimits).values({
      key, attempts: 1, resetsAt: sql`now() + interval '15 minutes'`,
    }).onConflictDoUpdate({
      target: loginRateLimits.key,
      set: {
        attempts: sql`case when ${loginRateLimits.resetsAt} <= now() then 1 else least(${loginRateLimits.attempts} + 1, ${bucket.limit + 1}) end`,
        resetsAt: sql`case when ${loginRateLimits.resetsAt} <= now() then now() + interval '15 minutes' else ${loginRateLimits.resetsAt} end`,
      },
    }).returning({
      attempts: loginRateLimits.attempts,
      retryAfter: sql<number>`ceil(extract(epoch from (${loginRateLimits.resetsAt} - now())))::int`,
    });
    if (counter.attempts > bucket.limit) return Math.max(1, counter.retryAfter);
  }
  // Bound housekeeping per request, retaining active windows during cleanup.
  await db.execute(sql`delete from ${loginRateLimits}
    where ${loginRateLimits.resetsAt} < now() - interval '1 day'
    and ${loginRateLimits.key} in (
    select ${loginRateLimits.key} from ${loginRateLimits}
    where ${loginRateLimits.resetsAt} < now() - interval '1 day' limit 100
  )`);
  return null;
}

export const checkLoginRateLimit: LoginRateLimiter = (request, email) =>
  checkAuthRateLimit(request, email);
