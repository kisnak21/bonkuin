-- Additive migration. Existing users and transactions retain their IDs.
CREATE TABLE IF NOT EXISTS personal_access (
  user_id bigint PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  access_id text NOT NULL UNIQUE,
  pin_hash text,
  recovery_hash text NOT NULL UNIQUE,
  created_at timestamp NOT NULL DEFAULT now(),
  updated_at timestamp NOT NULL DEFAULT now()
);
