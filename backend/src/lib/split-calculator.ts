import { normalizeParticipantNames } from "@/lib/validators";

export interface SplitCalcItem {
  id: string;
  name: string;
  price: number;
  participants: string[];
}

export interface SplitPersonShare {
  name: string;
  subtotal: number;
  taxShare: number;
  deliveryShare: number;
  total: number;
}

export interface SplitCalcResult {
  itemsSubtotal: number;
  totalTax: number;
  deliveryFee: number;
  grandTotal: number;
  perPerson: SplitPersonShare[];
  isComplete: boolean;
  unassignedItemIds: string[];
}

function appendTrailingZeroParticipants(
  rawNames: string[],
  canonicalOrder: string[],
  subtotals: Map<string, number>,
): void {
  for (const raw of rawNames) {
    const name = raw.trim();
    if (name.length > 0 && !subtotals.has(name)) {
      canonicalOrder.push(name);
      subtotals.set(name, 0);
    }
  }
}

function allocateProportional(params: {
  targetTotal: number;
  canonicalOrder: string[];
  subtotals: Map<string, number>;
  itemsSubtotal: number;
}): number[] {
  const { targetTotal, canonicalOrder, subtotals, itemsSubtotal } = params;
  const shares = canonicalOrder.map((name) =>
    Math.round((targetTotal * (subtotals.get(name) ?? 0)) / itemsSubtotal),
  );
  if (shares.length === 0) {
    return shares;
  }

  let diff = targetTotal - shares.reduce((sum, value) => sum + value, 0);
  if (diff === 0) {
    return shares;
  }

  const rankedIndices = canonicalOrder
    .map((_, index) => index)
    .sort((a, b) => {
      const subtotalDiff =
        (subtotals.get(canonicalOrder[b]) ?? 0) -
        (subtotals.get(canonicalOrder[a]) ?? 0);
      return subtotalDiff !== 0 ? subtotalDiff : a - b;
    });

  if (diff > 0) {
    shares[rankedIndices[0]] += diff;
    return shares;
  }

  // Guard against negative individual share when adjusting downward on tiny totals.
  for (const idx of rankedIndices) {
    if (diff === 0) break;
    if (shares[idx] <= 0) continue;
    const deduct = Math.min(-diff, shares[idx]);
    shares[idx] -= deduct;
    diff += deduct;
  }

  return shares;
}

/**
 * Computes proportional per-person split bill shares in whole Rupiah integers.
 * Parity port of mobile/lib/utils/split_calculator.dart.
 */
export function calculateSplitBill(params: {
  items: SplitCalcItem[];
  taxPercent: number;
  deliveryFee: number;
  knownParticipants?: string[];
}): SplitCalcResult {
  const safeTaxPercent =
    Number.isFinite(params.taxPercent) && params.taxPercent >= 0
      ? params.taxPercent
      : 0;
  const safeDeliveryFee =
    Number.isFinite(params.deliveryFee) && params.deliveryFee >= 0
      ? Math.trunc(params.deliveryFee)
      : 0;

  const canonicalOrder: string[] = [];
  const subtotals = new Map<string, number>();
  const unassignedItemIds: string[] = [];
  const zeroPricedParticipants: string[] = [];
  let itemsSubtotal = 0;

  for (const item of params.items) {
    const safePrice =
      Number.isFinite(item.price) && item.price >= 0
        ? Math.trunc(item.price)
        : 0;
    const uniqueParticipants = normalizeParticipantNames(item.participants);

    if (uniqueParticipants.length === 0) {
      if (safePrice > 0) {
        unassignedItemIds.push(item.id);
      }
      continue;
    }

    if (safePrice === 0) {
      zeroPricedParticipants.push(...uniqueParticipants);
      continue;
    }

    itemsSubtotal += safePrice;
    const count = uniqueParticipants.length;
    const baseShare = Math.floor(safePrice / count);
    const remainder = safePrice % count;

    for (let i = 0; i < count; i += 1) {
      const person = uniqueParticipants[i];
      if (!subtotals.has(person)) {
        canonicalOrder.push(person);
        subtotals.set(person, 0);
      }
      const extra = i < remainder ? 1 : 0;
      subtotals.set(person, (subtotals.get(person) ?? 0) + baseShare + extra);
    }
  }

  appendTrailingZeroParticipants(
    [...zeroPricedParticipants, ...(params.knownParticipants ?? [])],
    canonicalOrder,
    subtotals,
  );

  if (itemsSubtotal === 0) {
    return {
      itemsSubtotal: 0,
      totalTax: 0,
      deliveryFee: 0,
      grandTotal: 0,
      perPerson: canonicalOrder.map((name) => ({
        name,
        subtotal: 0,
        taxShare: 0,
        deliveryShare: 0,
        total: 0,
      })),
      isComplete: false,
      unassignedItemIds,
    };
  }

  const totalTax = Math.round((itemsSubtotal * safeTaxPercent) / 100);
  const taxShares = allocateProportional({
    targetTotal: totalTax,
    canonicalOrder,
    subtotals,
    itemsSubtotal,
  });
  const deliveryShares = allocateProportional({
    targetTotal: safeDeliveryFee,
    canonicalOrder,
    subtotals,
    itemsSubtotal,
  });

  const perPerson: SplitPersonShare[] = canonicalOrder.map((name, index) => {
    const subtotal = subtotals.get(name) ?? 0;
    const taxShare = taxShares[index];
    const deliveryShare = deliveryShares[index];
    return {
      name,
      subtotal,
      taxShare,
      deliveryShare,
      total: subtotal + taxShare + deliveryShare,
    };
  });

  return {
    itemsSubtotal,
    totalTax,
    deliveryFee: safeDeliveryFee,
    grandTotal: itemsSubtotal + totalTax + safeDeliveryFee,
    perPerson,
    isComplete: unassignedItemIds.length === 0,
    unassignedItemIds,
  };
}
