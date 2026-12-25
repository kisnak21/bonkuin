import {
  bigint,
  bigserial,
  date,
  index,
  integer,
  jsonb,
  numeric,
  pgTable,
  primaryKey,
  text,
  timestamp,
} from "drizzle-orm/pg-core";

export const users = pgTable("users", {
  id: bigserial("id", { mode: "number" }).primaryKey(),
  name: text("name").notNull(),
  email: text("email").notNull().unique(),
  passwordHash: text("password_hash").notNull(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});

export const apiTokens = pgTable("api_tokens", {
  id: bigserial("id", { mode: "number" }).primaryKey(),
  userId: bigint("user_id", { mode: "number" })
    .notNull()
    .references(() => users.id, { onDelete: "cascade" }),
  tokenHash: text("token_hash").notNull().unique(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
  expiresAt: timestamp("expires_at"),
});

export const personalAccess = pgTable("personal_access", {
  userId: bigint("user_id", { mode: "number" }).primaryKey()
    .references(() => users.id, { onDelete: "cascade" }),
  accessId: text("access_id").notNull().unique(),
  pinHash: text("pin_hash"),
  recoveryHash: text("recovery_hash").notNull().unique(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
  updatedAt: timestamp("updated_at").defaultNow().notNull(),
});

export const expenses = pgTable(
  "expenses",
  {
    id: bigserial("id", { mode: "number" }).primaryKey(),
    userId: bigint("user_id", { mode: "number" })
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    amount: bigint("amount", { mode: "number" }).notNull(),
    category: text("category").notNull(),
    note: text("note"),
    spentAt: date("spent_at", { mode: "string" }).notNull(),
    source: text("source").notNull().default("manual"),
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (table) => [
    index("expenses_user_spent_at_idx").on(table.userId, table.spentAt),
  ],
);

export const splitBills = pgTable("split_bills", {
  id: bigserial("id", { mode: "number" }).primaryKey(),
  userId: bigint("user_id", { mode: "number" })
    .notNull()
    .references(() => users.id, { onDelete: "cascade" }),
  title: text("title").notNull(),
  taxPercent: numeric("tax_percent", { precision: 5, scale: 2 })
    .notNull()
    .default("0"),
  deliveryFee: bigint("delivery_fee", { mode: "number" }).notNull().default(0),
  totalAmount: bigint("total_amount", { mode: "number" }).notNull(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});

export const splitBillItems = pgTable("split_bill_items", {
  id: bigserial("id", { mode: "number" }).primaryKey(),
  splitBillId: bigint("split_bill_id", { mode: "number" })
    .notNull()
    .references(() => splitBills.id, { onDelete: "cascade" }),
  name: text("name").notNull(),
  price: bigint("price", { mode: "number" }).notNull(),
  participantsJson: jsonb("participants_json").$type<string[]>().notNull(),
  createdAt: timestamp("created_at").defaultNow().notNull(),
});

export const idempotencyRequests = pgTable(
  "idempotency_requests",
  {
    userId: bigint("user_id", { mode: "number" })
      .notNull()
      .references(() => users.id, { onDelete: "cascade" }),
    operation: text("operation").notNull(),
    key: text("key").notNull(),
    requestHash: text("request_hash").notNull(),
    responseBody: jsonb("response_body").$type<unknown>(),
    createdAt: timestamp("created_at").defaultNow().notNull(),
  },
  (table) => [primaryKey({ columns: [table.userId, table.operation, table.key] })],
);

export const loginRateLimits = pgTable(
  "login_rate_limits",
  {
    key: text("key").primaryKey(),
    attempts: integer("attempts").notNull(),
    resetsAt: timestamp("resets_at", { withTimezone: true }).notNull(),
  },
  (table) => [index("login_rate_limits_resets_at_idx").on(table.resetsAt)],
);

export type UserRow = typeof users.$inferSelect;
export type NewUserRow = typeof users.$inferInsert;
export type ApiTokenRow = typeof apiTokens.$inferSelect;
export type ExpenseRow = typeof expenses.$inferSelect;
export type NewExpenseRow = typeof expenses.$inferInsert;
export type SplitBillRow = typeof splitBills.$inferSelect;
export type SplitBillItemRow = typeof splitBillItems.$inferSelect;
