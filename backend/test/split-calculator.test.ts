import { describe, expect, it } from "bun:test";
import {
  calculateSplitBill,
  type SplitCalcResult,
} from "../src/lib/split-calculator";

function assertInvariants(result: SplitCalcResult) {
  const sumSubtotal = result.perPerson.reduce((sum, p) => sum + p.subtotal, 0);
  const sumTax = result.perPerson.reduce((sum, p) => sum + p.taxShare, 0);
  const sumDelivery = result.perPerson.reduce(
    (sum, p) => sum + p.deliveryShare,
    0,
  );
  const sumTotal = result.perPerson.reduce((sum, p) => sum + p.total, 0);

  expect(sumSubtotal).toBe(result.itemsSubtotal);
  expect(sumTax).toBe(result.totalTax);
  expect(sumDelivery).toBe(result.deliveryFee);
  expect(sumTotal).toBe(result.grandTotal);

  for (const person of result.perPerson) {
    expect(person.subtotal).toBeGreaterThanOrEqual(0);
    expect(person.taxShare).toBeGreaterThanOrEqual(0);
    expect(person.deliveryShare).toBeGreaterThanOrEqual(0);
    expect(person.total).toBe(
      person.subtotal + person.taxShare + person.deliveryShare,
    );
  }
}

describe("calculateSplitBill Flutter Dart parity", () => {
  it("calculates equal split with proportional tax and delivery", () => {
    const result = calculateSplitBill({
      items: [
        {
          id: "1",
          name: "Ayam bakar",
          price: 30000,
          participants: ["Aku", "Budi"],
        },
      ],
      taxPercent: 10,
      deliveryFee: 12000,
    });

    expect(result.isComplete).toBe(true);
    expect(result.unassignedItemIds).toEqual([]);
    expect(result.itemsSubtotal).toBe(30000);
    expect(result.totalTax).toBe(3000);
    expect(result.deliveryFee).toBe(12000);
    expect(result.grandTotal).toBe(45000);
    expect(result.perPerson).toEqual([
      {
        name: "Aku",
        subtotal: 15000,
        taxShare: 1500,
        deliveryShare: 6000,
        total: 22500,
      },
      {
        name: "Budi",
        subtotal: 15000,
        taxShare: 1500,
        deliveryShare: 6000,
        total: 22500,
      },
    ]);
    assertInvariants(result);
  });

  it("distributes item remainder 1-2 Rp deterministically without losing Rupiah", () => {
    const result = calculateSplitBill({
      items: [
        {
          id: "1",
          name: "Es teh",
          price: 10000,
          participants: ["Aku", "Budi", "Citra"],
        },
      ],
      taxPercent: 0,
      deliveryFee: 0,
    });

    expect(result.isComplete).toBe(true);
    expect(result.perPerson.map((p) => p.subtotal)).toEqual([3334, 3333, 3333]);
    assertInvariants(result);
  });

  it("assigns rounding diff to largest subtotal participant", () => {
    const result = calculateSplitBill({
      items: [
        { id: "1", name: "Snack", price: 10001, participants: ["Aku"] },
        { id: "2", name: "Steak", price: 50000, participants: ["Budi"] },
      ],
      taxPercent: 11,
      deliveryFee: 1000,
    });

    expect(result.isComplete).toBe(true);
    const budi = result.perPerson.find((p) => p.name === "Budi");
    expect(budi?.subtotal).toBe(50000);
    assertInvariants(result);
  });

  it("breaks tie using first appearance in items rather than knownParticipants order", () => {
    const result = calculateSplitBill({
      knownParticipants: ["Citra", "Budi", "Aku"],
      items: [
        { id: "1", name: "Item A", price: 10000, participants: ["Budi"] },
        { id: "2", name: "Item B", price: 10000, participants: ["Aku"] },
        { id: "3", name: "Item C", price: 10000, participants: ["Citra"] },
      ],
      taxPercent: 0,
      deliveryFee: 2,
    });

    expect(result.isComplete).toBe(true);
    expect(result.perPerson.find((p) => p.name === "Budi")?.deliveryShare).toBe(
      0,
    );
    expect(result.perPerson.find((p) => p.name === "Aku")?.deliveryShare).toBe(
      1,
    );
    expect(result.perPerson.find((p) => p.name === "Citra")?.deliveryShare).toBe(
      1,
    );
    assertInvariants(result);
  });

  it("deduplicates repeated participant names inside a single item", () => {
    const result = calculateSplitBill({
      items: [
        {
          id: "1",
          name: "Kopi",
          price: 20000,
          participants: ["  Aku ", "Aku", "Budi"],
        },
      ],
      taxPercent: 0,
      deliveryFee: 0,
    });

    expect(result.perPerson.length).toBe(2);
    expect(result.perPerson[0].subtotal).toBe(10000);
    expect(result.perPerson[1].subtotal).toBe(10000);
    assertInvariants(result);
  });

  it("marks incomplete and excludes unassigned price > 0 items", () => {
    const result = calculateSplitBill({
      items: [
        { id: "1", name: "Ayam", price: 30000, participants: ["Aku", "Budi"] },
        { id: "2", name: "Belum dipilih", price: 15000, participants: [] },
      ],
      taxPercent: 10,
      deliveryFee: 10000,
    });

    expect(result.isComplete).toBe(false);
    expect(result.unassignedItemIds).toEqual(["2"]);
    expect(result.itemsSubtotal).toBe(30000);
    assertInvariants(result);
  });

  it("returns incomplete zero totals when itemsSubtotal is 0 even with deliveryFee > 0", () => {
    const result = calculateSplitBill({
      knownParticipants: ["Aku", "Budi"],
      items: [],
      taxPercent: 10,
      deliveryFee: 12000,
    });

    expect(result.isComplete).toBe(false);
    expect(result.itemsSubtotal).toBe(0);
    expect(result.totalTax).toBe(0);
    expect(result.deliveryFee).toBe(0);
    expect(result.grandTotal).toBe(0);
    expect(result.perPerson.every((p) => p.total === 0)).toBe(true);
    assertInvariants(result);
  });

  it("appends non-participating knownParticipants at the end with zero shares", () => {
    const result = calculateSplitBill({
      knownParticipants: ["Citra", "Aku", "Budi"],
      items: [
        { id: "1", name: "Ayam", price: 20000, participants: ["Aku", "Budi"] },
      ],
      taxPercent: 0,
      deliveryFee: 0,
    });

    expect(result.isComplete).toBe(true);
    expect(result.perPerson.map((p) => p.name)).toEqual(["Aku", "Budi", "Citra"]);
    expect(result.perPerson[2].total).toBe(0);
    assertInvariants(result);
  });

  it("ignores Rp 0 items when establishing canonicalOrder tie-breaks", () => {
    const result = calculateSplitBill({
      knownParticipants: ["Aku", "Budi", "Citra"],
      items: [
        {
          id: "0",
          name: "Kosong",
          price: 0,
          participants: ["Aku", "Budi", "Citra"],
        },
        { id: "1", name: "Item Budi", price: 10000, participants: ["Budi"] },
        { id: "2", name: "Item Aku", price: 10000, participants: ["Aku"] },
        { id: "3", name: "Item Citra", price: 10000, participants: ["Citra"] },
      ],
      taxPercent: 0,
      deliveryFee: 1,
    });

    expect(result.perPerson.find((p) => p.name === "Budi")?.deliveryShare).toBe(
      1,
    );
    expect(result.perPerson.find((p) => p.name === "Aku")?.deliveryShare).toBe(
      0,
    );
    expect(result.perPerson.find((p) => p.name === "Citra")?.deliveryShare).toBe(
      0,
    );
    assertInvariants(result);
  });

  it("cascades negative rounding diff across multiple participants without negative shares", () => {
    const result = calculateSplitBill({
      items: [
        { id: "1", name: "Porsi 1", price: 10000, participants: ["Aku"] },
        { id: "2", name: "Porsi 2", price: 10000, participants: ["Budi"] },
        { id: "3", name: "Porsi 3", price: 10000, participants: ["Citra"] },
        { id: "4", name: "Porsi 4", price: 10000, participants: ["Dian"] },
        { id: "5", name: "Porsi 5", price: 10000, participants: ["Eka"] },
      ],
      taxPercent: 0,
      deliveryFee: 3,
    });

    expect(result.perPerson.map((p) => p.deliveryShare)).toEqual([
      0, 0, 1, 1, 1,
    ]);
    assertInvariants(result);
  });
});
