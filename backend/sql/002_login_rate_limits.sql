CREATE TABLE IF NOT EXISTS "login_rate_limits" (
  "key" text PRIMARY KEY,
  "attempts" integer NOT NULL,
  "resets_at" timestamptz NOT NULL
);

CREATE INDEX IF NOT EXISTS "login_rate_limits_resets_at_idx"
  ON "login_rate_limits" ("resets_at");
