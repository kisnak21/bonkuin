import 'package:bonkuin/utils/split_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void _assertInvariants(SplitCalcResult result) {
  final sumSubtotal = result.perPerson.fold<int>(0, (s, p) => s + p.subtotal);
  final sumTax = result.perPerson.fold<int>(0, (s, p) => s + p.taxShare);
  final sumDelivery = result.perPerson.fold<int>(
    0,
    (s, p) => s + p.deliveryShare,
  );
  final sumTotal = result.perPerson.fold<int>(0, (s, p) => s + p.total);

  expect(sumSubtotal, result.itemsSubtotal);
  expect(sumTax, result.totalTax);
  expect(sumDelivery, result.deliveryFee);
  expect(sumTotal, result.grandTotal);
  for (final p in result.perPerson) {
    expect(p.subtotal, greaterThanOrEqualTo(0));
    expect(p.taxShare, greaterThanOrEqualTo(0));
    expect(p.deliveryShare, greaterThanOrEqualTo(0));
    expect(p.total, p.subtotal + p.taxShare + p.deliveryShare);
  }
}

void main() {
  group('calculateSplitBill', () {
    test('calculates equal split with proportional tax and delivery', () {
      final result = calculateSplitBill(
        items: const [
          SplitCalcItem(
            id: '1',
            name: 'Ayam bakar',
            price: 30000,
            participants: ['Aku', 'Budi'],
          ),
        ],
        taxPercent: 10,
        deliveryFee: 12000,
      );

      expect(result.isComplete, isTrue);
      expect(result.unassignedItemIds, isEmpty);
      expect(result.itemsSubtotal, 30000);
      expect(result.totalTax, 3000);
      expect(result.deliveryFee, 12000);
      expect(result.grandTotal, 45000);
      expect(result.perPerson.length, 2);
      expect(
        result.perPerson[0],
        const SplitPersonShare(
          name: 'Aku',
          subtotal: 15000,
          taxShare: 1500,
          deliveryShare: 6000,
          total: 22500,
        ),
      );
      expect(
        result.perPerson[1],
        const SplitPersonShare(
          name: 'Budi',
          subtotal: 15000,
          taxShare: 1500,
          deliveryShare: 6000,
          total: 22500,
        ),
      );
      _assertInvariants(result);
    });

    test('distributes item remainder 1-2 Rp deterministically without losing Rupiah', () {
      final result = calculateSplitBill(
        items: const [
          SplitCalcItem(
            id: '1',
            name: 'Es teh',
            price: 10000,
            participants: ['Aku', 'Budi', 'Citra'],
          ),
        ],
        taxPercent: 0,
        deliveryFee: 0,
      );

      expect(result.isComplete, isTrue);
      expect(result.perPerson.map((p) => p.subtotal).toList(), [3334, 3333, 3333]);
      _assertInvariants(result);
    });

    test('assigns rounding diff to largest subtotal participant', () {
      final result = calculateSplitBill(
        items: const [
          SplitCalcItem(
            id: '1',
            name: 'Snack',
            price: 10001,
            participants: ['Aku'],
          ),
          SplitCalcItem(
            id: '2',
            name: 'Steak',
            price: 50000,
            participants: ['Budi'],
          ),
        ],
        taxPercent: 11,
        deliveryFee: 1000,
      );

      expect(result.isComplete, isTrue);
      final budi = result.perPerson.firstWhere((p) => p.name == 'Budi');
      expect(budi.subtotal, 50000);
      _assertInvariants(result);
    });

    test('breaks tie using first appearance in items rather than knownParticipants order', () {
      final result = calculateSplitBill(
        knownParticipants: const ['Citra', 'Budi', 'Aku'],
        items: const [
          SplitCalcItem(
            id: '1',
            name: 'Item A',
            price: 10000,
            participants: ['Budi'],
          ),
          SplitCalcItem(
            id: '2',
            name: 'Item B',
            price: 10000,
            participants: ['Aku'],
          ),
          SplitCalcItem(
            id: '3',
            name: 'Item C',
            price: 10000,
            participants: ['Citra'],
          ),
        ],
        taxPercent: 0,
        deliveryFee: 2,
      );

      expect(result.isComplete, isTrue);
      // 2 * 10000 / 30000 = 0.667 -> round 1 each (sum 3), diff = -1
      // First appearance in items is Budi, so Budi receives -1 (0), Aku=1, Citra=1.
      final budi = result.perPerson.firstWhere((p) => p.name == 'Budi');
      final aku = result.perPerson.firstWhere((p) => p.name == 'Aku');
      final citra = result.perPerson.firstWhere((p) => p.name == 'Citra');
      expect(budi.deliveryShare, 0);
      expect(aku.deliveryShare, 1);
      expect(citra.deliveryShare, 1);
      _assertInvariants(result);
    });

    test('deduplicates repeated participant names inside a single item', () {
      final result = calculateSplitBill(
        items: const [
          SplitCalcItem(
            id: '1',
            name: 'Kopi',
            price: 20000,
            participants: ['Aku', 'Aku', 'Budi'],
          ),
        ],
        taxPercent: 0,
        deliveryFee: 0,
      );

      expect(result.perPerson.length, 2);
      expect(result.perPerson[0].subtotal, 10000);
      expect(result.perPerson[1].subtotal, 10000);
      _assertInvariants(result);
    });

    test('marks incomplete and excludes unassigned price > 0 items', () {
      final result = calculateSplitBill(
        items: const [
          SplitCalcItem(
            id: '1',
            name: 'Ayam',
            price: 30000,
            participants: ['Aku', 'Budi'],
          ),
          SplitCalcItem(
            id: '2',
            name: 'Belum dipilih',
            price: 15000,
            participants: [],
          ),
        ],
        taxPercent: 10,
        deliveryFee: 10000,
      );

      expect(result.isComplete, isFalse);
      expect(result.unassignedItemIds, {'2'});
      expect(result.itemsSubtotal, 30000);
      _assertInvariants(result);
    });

    test('returns incomplete zero totals when itemsSubtotal is 0 even with deliveryFee > 0', () {
      final result = calculateSplitBill(
        knownParticipants: const ['Aku', 'Budi'],
        items: const [],
        taxPercent: 10,
        deliveryFee: 12000,
      );

      expect(result.isComplete, isFalse);
      expect(result.itemsSubtotal, 0);
      expect(result.totalTax, 0);
      expect(result.deliveryFee, 0);
      expect(result.grandTotal, 0);
      expect(result.perPerson.every((p) => p.total == 0), isTrue);
      _assertInvariants(result);
    });

    test('appends non-participating knownParticipants at the end with zero shares', () {
      final result = calculateSplitBill(
        knownParticipants: const ['Citra', 'Aku', 'Budi'],
        items: const [
          SplitCalcItem(
            id: '1',
            name: 'Ayam',
            price: 20000,
            participants: ['Aku', 'Budi'],
          ),
        ],
        taxPercent: 0,
        deliveryFee: 0,
      );

      expect(result.isComplete, isTrue);
      expect(result.perPerson.map((p) => p.name).toList(), ['Aku', 'Budi', 'Citra']);
      expect(result.perPerson[2].total, 0);
      _assertInvariants(result);
    });

    test('ignores Rp 0 items when establishing canonicalOrder tie-breaks', () {
      final result = calculateSplitBill(
        knownParticipants: const ['Aku', 'Budi', 'Citra'],
        items: const [
          SplitCalcItem(
            id: '0',
            name: 'Kosong',
            price: 0,
            participants: ['Aku', 'Budi', 'Citra'],
          ),
          SplitCalcItem(
            id: '1',
            name: 'Item Budi',
            price: 10000,
            participants: ['Budi'],
          ),
          SplitCalcItem(
            id: '2',
            name: 'Item Aku',
            price: 10000,
            participants: ['Aku'],
          ),
          SplitCalcItem(
            id: '3',
            name: 'Item Citra',
            price: 10000,
            participants: ['Citra'],
          ),
        ],
        taxPercent: 0,
        deliveryFee: 1,
      );

      // Stripping price == 0 items puts Budi first; diff (+1) goes to Budi.
      final budi = result.perPerson.firstWhere((p) => p.name == 'Budi');
      final aku = result.perPerson.firstWhere((p) => p.name == 'Aku');
      final citra = result.perPerson.firstWhere((p) => p.name == 'Citra');
      expect(budi.deliveryShare, 1);
      expect(aku.deliveryShare, 0);
      expect(citra.deliveryShare, 0);
      _assertInvariants(result);
    });

    test('cascades negative rounding diff across multiple participants without negative shares', () {
      final result = calculateSplitBill(
        items: const [
          SplitCalcItem(id: '1', name: 'Porsi 1', price: 10000, participants: ['Aku']),
          SplitCalcItem(id: '2', name: 'Porsi 2', price: 10000, participants: ['Budi']),
          SplitCalcItem(id: '3', name: 'Porsi 3', price: 10000, participants: ['Citra']),
          SplitCalcItem(id: '4', name: 'Porsi 4', price: 10000, participants: ['Dian']),
          SplitCalcItem(id: '5', name: 'Porsi 5', price: 10000, participants: ['Eka']),
        ],
        taxPercent: 0,
        deliveryFee: 3,
      );

      // 3 * 10000 / 50000 = 0.6 -> round 1 each (sum 5), diff = -2.
      // Diff cascades by 1 across Aku and Budi so no share drops below zero.
      expect(result.perPerson.map((p) => p.deliveryShare).toList(), [0, 0, 1, 1, 1]);
      _assertInvariants(result);
    });
  });
}
