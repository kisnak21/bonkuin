import { z } from "zod";

export const EXPENSE_CATEGORIES = [
  "Makan",
  "Ngopi",
  "Transport",
  "Lainnya",
] as const;

export type ExpenseCategory = (typeof EXPENSE_CATEGORIES)[number];

const CALENDAR_DATE_PATTERN = /^(\d{4})-(\d{2})-(\d{2})$/;
const YEAR_MONTH_PATTERN = /^\d{4}-(0[1-9]|1[0-2])$/;
const POSITIVE_INT_ID_PATTERN = /^[1-9]\d*$/;

export function isValidCalendarDate(value: string): boolean {
  const match = CALENDAR_DATE_PATTERN.exec(value);
  if (!match) return false;

  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);
  const parsed = new Date(Date.UTC(year, month - 1, day));

  return (
    parsed.getUTCFullYear() === year &&
    parsed.getUTCMonth() === month - 1 &&
    parsed.getUTCDate() === day
  );
}

/**
 * Trims participant names, omits blank entries, and deduplicates preserving order
 * to match mobile/lib/utils/split_calculator.dart.
 */
export function normalizeParticipantNames(rawNames: string[]): string[] {
  const seen = new Set<string>();
  const result: string[] = [];
  for (const raw of rawNames) {
    const trimmed = raw.trim();
    if (trimmed.length > 0 && !seen.has(trimmed)) {
      seen.add(trimmed);
      result.push(trimmed);
    }
  }
  return result;
}

export const loginSchema = z.object({
  email: z
    .string()
    .trim()
    .toLowerCase()
    .max(254, "Email terlalu panjang.")
    .pipe(z.email("Format email belum valid.")),
  password: z
    .string()
    .min(1, "Kata sandi wajib diisi.")
    .max(256, "Kata sandi maksimal 256 karakter."),
});

export const monthQuerySchema = z.object({
  month: z
    .string()
    .regex(YEAR_MONTH_PATTERN, "Format parameter month harus YYYY-MM."),
});

export const createExpenseSchema = z.object({
  amount: z
    .number()
    .int("Nominal harus berupa bilangan bulat Rupiah.")
    .positive("Nominal harus lebih dari 0.")
    .max(999_999_999, "Nominal melebihi batas maksimum."),
  category: z.enum(EXPENSE_CATEGORIES),
  note: z
    .string()
    .trim()
    .max(80, "Catatan maksimal 80 karakter.")
    .nullish()
    .transform((value) => (value && value.length > 0 ? value : null)),
  spent_at: z
    .string()
    .refine(isValidCalendarDate, "Format tanggal spent_at tidak valid."),
});

export const updateExpenseSchema = createExpenseSchema.partial().strict().refine(
  (value) => Object.keys(value).length > 0,
  "Isi minimal satu perubahan pengeluaran.",
);

export const expenseIdParamSchema = z.object({
  id: z
    .string()
    .regex(POSITIVE_INT_ID_PATTERN, "ID pengeluaran harus angka positif.")
    .transform((value) => Number(value))
    .refine(Number.isSafeInteger, "ID pengeluaran terlalu besar."),
});

export const splitBillIdParamSchema = z.object({
  id: z
    .string()
    .regex(POSITIVE_INT_ID_PATTERN, "ID tagihan harus angka positif.")
    .transform(Number)
    .refine(Number.isSafeInteger, "ID tagihan terlalu besar."),
});

export const splitBillHistoryQuerySchema = z.object({
  before_id: splitBillIdParamSchema.shape.id.optional(),
  limit: z
    .string()
    .regex(POSITIVE_INT_ID_PATTERN, "Batas riwayat harus angka positif.")
    .transform(Number)
    .refine((value) => value <= 50, "Maksimal 50 tagihan per halaman.")
    .default(20),
});

export const splitBillItemInputSchema = z.object({
  id: z
    .string()
    .max(80, "ID item terlalu panjang.")
    .optional()
    .transform((value) => {
      const trimmed = value?.trim();
      return trimmed && trimmed.length > 0 ? trimmed : undefined;
    }),
  name: z
    .string()
    .trim()
    .max(120, "Nama item maksimal 120 karakter.")
    .default(""),
  price: z
    .number()
    .int("Harga item harus berupa bilangan bulat Rupiah.")
    .nonnegative("Harga item tidak boleh negatif.")
    .max(999_999_999, "Harga item melebihi batas maksimum."),
  participants: z
    .array(z.string().max(80, "Nama peserta terlalu panjang."))
    .max(50, "Maksimal 50 peserta per item.")
    .transform(normalizeParticipantNames),
});

export const createSplitBillSchema = z
  .object({
    title: z
      .string()
      .trim()
      .max(120, "Judul tagihan maksimal 120 karakter.")
      .default(""),
    tax_percent: z
      .number()
      .finite("Persentase pajak tidak valid.")
      .min(0, "Pajak tidak boleh negatif.")
      .max(100, "Pajak maksimal 100%.")
      .default(0),
    delivery_fee: z
      .number()
      .int("Ongkir harus berupa bilangan bulat Rupiah.")
      .nonnegative("Ongkir tidak boleh negatif.")
      .max(999_999_999, "Ongkir melebihi batas maksimum.")
      .default(0),
    my_name: z
      .string()
      .trim()
      .min(1, "Nama peserta utama wajib diisi.")
      .max(80, "Nama peserta utama terlalu panjang."),
    save_my_share: z.boolean().default(true),
    category: z.enum(EXPENSE_CATEGORIES).default("Makan"),
    spent_at: z
      .string()
      .refine(isValidCalendarDate, "Format tanggal spent_at tidak valid.")
      .optional(),
    items: z
      .array(splitBillItemInputSchema)
      .min(1, "Minimal harus ada 1 item tagihan.")
      .max(100, "Maksimal 100 item tagihan."),
  })
  .superRefine((data, ctx) => {
    const pricedItems = data.items.filter((item) => item.price > 0);
    if (pricedItems.length === 0) {
      ctx.addIssue({
        code: "custom",
        path: ["items"],
        message: "Minimal 1 item harus memiliki harga lebih dari Rp 0.",
      });
      return;
    }

    data.items.forEach((item, index) => {
      if (item.price > 0 && item.participants.length === 0) {
        ctx.addIssue({
          code: "custom",
          path: ["items", index, "participants"],
          message: "Setiap item berharga wajib memiliki minimal 1 peserta.",
        });
      }
    });
  });

export type LoginInput = z.infer<typeof loginSchema>;
export type MonthQuery = z.infer<typeof monthQuerySchema>;
export type CreateExpenseInput = z.infer<typeof createExpenseSchema>;
export type UpdateExpenseInput = z.infer<typeof updateExpenseSchema>;
export type CreateSplitBillInput = z.infer<typeof createSplitBillSchema>;
