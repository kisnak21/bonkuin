import { describe, expect, it } from "bun:test";
import { verifyPassword } from "../src/lib/auth";
import { seedDemoUser, type SeedUserRecord, type SeedUserStore } from "../src/db/seed";

function createInMemorySeedStore(): SeedUserStore & {
  records: SeedUserRecord[];
} {
  const records: SeedUserRecord[] = [];

  return {
    records,
    async insertIfMissing(input) {
      const existing = records.find((row) => row.email === input.email);
      if (existing) {
        return null;
      }
      const created: SeedUserRecord = {
        id: records.length + 1,
        name: input.name,
        email: input.email,
        passwordHash: input.passwordHash,
      };
      records.push(created);
      return created;
    },
    async findByEmail(email) {
      return records.find((row) => row.email === email) ?? null;
    },
  };
}

describe("seedDemoUser", () => {
  it("creates normalized demo user with scrypt-hashed password", async () => {
    const store = createInMemorySeedStore();
    const result = await seedDemoUser(store, {
      name: "  Kresna  ",
      email: "  Kresna@Bonkuin.id ",
      password: "unique-demo-pass-123",
    });

    expect(result.created).toBe(true);
    expect(result.user).toEqual({
      id: 1,
      name: "Kresna",
      email: "kresna@bonkuin.id",
    });
    expect(store.records.length).toBe(1);
    expect(
      await verifyPassword("unique-demo-pass-123", store.records[0].passwordHash),
    ).toBe(true);
  });

  it("is idempotent on repeat runs without overwriting existing user", async () => {
    const store = createInMemorySeedStore();
    const first = await seedDemoUser(store, {
      name: "Kresna",
      email: "kresna@bonkuin.id",
      password: "unique-demo-pass-123",
    });
    const firstHash = store.records[0].passwordHash;

    const second = await seedDemoUser(store, {
      name: "Different Name",
      email: "kresna@bonkuin.id",
      password: "other-unique-pass-456",
    });

    expect(first.created).toBe(true);
    expect(second.created).toBe(false);
    expect(second.user).toEqual(first.user);
    expect(store.records.length).toBe(1);
    expect(store.records[0].passwordHash).toBe(firstHash);
  });

  it("rejects weak or placeholder seed passwords", async () => {
    const store = createInMemorySeedStore();
    await expect(
      seedDemoUser(store, {
        name: "Kresna",
        email: "kresna@bonkuin.id",
        password: "short",
      }),
    ).rejects.toThrow("12 to 256 characters");
    await expect(
      seedDemoUser(store, {
        name: "Kresna",
        email: "kresna@bonkuin.id",
        password: "REPLACE_WITH_REAL_PASSWORD",
      }),
    ).rejects.toThrow("12 to 256 characters");
  });
});
