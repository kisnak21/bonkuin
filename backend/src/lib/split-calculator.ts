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

export class SplitCalculatorNotImplementedError extends Error {
  readonly code = "NOT_IMPLEMENTED";

  constructor() {
    super(
      "Server-side split calculator is not implemented in scaffold phase.",
    );
    this.name = "SplitCalculatorNotImplementedError";
  }
}

/**
 * Contract matching mobile/lib/utils/split_calculator.dart.
 * Deterministic Rupiah rounding port lands in the Stage 2 API phase.
 */
export function calculateSplitBill(params: {
  items: SplitCalcItem[];
  taxPercent: number;
  deliveryFee: number;
  knownParticipants?: string[];
}): SplitCalcResult {
  void params;
  throw new SplitCalculatorNotImplementedError();
}
