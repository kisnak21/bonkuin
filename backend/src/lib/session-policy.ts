const DAY_MS = 24 * 60 * 60 * 1000;

export function sessionLifetimeMs(): number {
  const days = Number(process.env.SESSION_TTL_DAYS ?? 30);
  if (!Number.isInteger(days) || days < 1 || days > 90) {
    throw new Error("SESSION_TTL_DAYS must be an integer from 1 to 90.");
  }
  return days * DAY_MS;
}
