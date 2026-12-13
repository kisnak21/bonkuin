import 'package:equatable/equatable.dart';

class SplitCalcItem extends Equatable {
  const SplitCalcItem({
    required this.id,
    required this.name,
    required this.price,
    required this.participants,
  });

  final String id;
  final String name;
  final int price;
  final List<String> participants;

  @override
  List<Object?> get props => [id, name, price, participants];
}

class SplitPersonShare extends Equatable {
  const SplitPersonShare({
    required this.name,
    required this.subtotal,
    required this.taxShare,
    required this.deliveryShare,
    required this.total,
  });

  final String name;
  final int subtotal;
  final int taxShare;
  final int deliveryShare;
  final int total;

  @override
  List<Object?> get props => [name, subtotal, taxShare, deliveryShare, total];
}

class SplitCalcResult extends Equatable {
  const SplitCalcResult({
    required this.itemsSubtotal,
    required this.totalTax,
    required this.deliveryFee,
    required this.grandTotal,
    required this.perPerson,
    required this.isComplete,
    required this.unassignedItemIds,
  });

  final int itemsSubtotal;
  final int totalTax;
  final int deliveryFee;
  final int grandTotal;
  final List<SplitPersonShare> perPerson;
  final bool isComplete;
  final Set<String> unassignedItemIds;

  @override
  List<Object?> get props => [
    itemsSubtotal,
    totalTax,
    deliveryFee,
    grandTotal,
    perPerson,
    isComplete,
    unassignedItemIds,
  ];
}

/// Computes proportional per-person split bill shares in whole Rupiah integers.
/// Rounding ties break deterministically by first appearance across [items].
SplitCalcResult calculateSplitBill({
  required List<SplitCalcItem> items,
  required double taxPercent,
  required int deliveryFee,
  List<String> knownParticipants = const [],
}) {
  final safeTaxPercent = taxPercent < 0 ? 0.0 : taxPercent;
  final safeDeliveryFee = deliveryFee < 0 ? 0 : deliveryFee;
  final canonicalOrder = <String>[];
  final subtotals = <String, int>{};
  final unassignedIds = <String>{};
  final zeroPricedParticipants = <String>[];
  var itemsSubtotal = 0;

  for (final item in items) {
    final safePrice = item.price < 0 ? 0 : item.price;
    final uniqueParticipants = _dedupeNames(item.participants);
    if (uniqueParticipants.isEmpty) {
      if (safePrice > 0) unassignedIds.add(item.id);
      continue;
    }
    if (safePrice == 0) {
      zeroPricedParticipants.addAll(uniqueParticipants);
      continue;
    }

    itemsSubtotal += safePrice;
    final count = uniqueParticipants.length;
    final baseShare = safePrice ~/ count;
    final remainder = safePrice % count;

    for (var i = 0; i < count; i++) {
      final person = uniqueParticipants[i];
      if (!subtotals.containsKey(person)) {
        canonicalOrder.add(person);
        subtotals[person] = 0;
      }
      final extra = i < remainder ? 1 : 0;
      subtotals[person] = subtotals[person]! + baseShare + extra;
    }
  }

  for (final rawName in [...zeroPricedParticipants, ...knownParticipants]) {
    final name = rawName.trim();
    if (name.isNotEmpty && !subtotals.containsKey(name)) {
      canonicalOrder.add(name);
      subtotals[name] = 0;
    }
  }

  if (itemsSubtotal == 0) {
    return SplitCalcResult(
      itemsSubtotal: 0,
      totalTax: 0,
      deliveryFee: 0,
      grandTotal: 0,
      perPerson: [
        for (final name in canonicalOrder)
          SplitPersonShare(
            name: name,
            subtotal: 0,
            taxShare: 0,
            deliveryShare: 0,
            total: 0,
          ),
      ],
      isComplete: false,
      unassignedItemIds: Set.unmodifiable(unassignedIds),
    );
  }

  final totalTax = (itemsSubtotal * safeTaxPercent / 100.0).round();
  final taxShares = _allocateProportional(
    targetTotal: totalTax,
    canonicalOrder: canonicalOrder,
    subtotals: subtotals,
    itemsSubtotal: itemsSubtotal,
  );
  final deliveryShares = _allocateProportional(
    targetTotal: safeDeliveryFee,
    canonicalOrder: canonicalOrder,
    subtotals: subtotals,
    itemsSubtotal: itemsSubtotal,
  );

  final shares = <SplitPersonShare>[];
  for (var i = 0; i < canonicalOrder.length; i++) {
    final name = canonicalOrder[i];
    final subtotal = subtotals[name]!;
    final tax = taxShares[i];
    final delivery = deliveryShares[i];
    shares.add(
      SplitPersonShare(
        name: name,
        subtotal: subtotal,
        taxShare: tax,
        deliveryShare: delivery,
        total: subtotal + tax + delivery,
      ),
    );
  }

  return SplitCalcResult(
    itemsSubtotal: itemsSubtotal,
    totalTax: totalTax,
    deliveryFee: safeDeliveryFee,
    grandTotal: itemsSubtotal + totalTax + safeDeliveryFee,
    perPerson: List.unmodifiable(shares),
    isComplete: unassignedIds.isEmpty,
    unassignedItemIds: Set.unmodifiable(unassignedIds),
  );
}

List<String> _dedupeNames(List<String> rawNames) {
  final seen = <String>{};
  final result = <String>[];
  for (final raw in rawNames) {
    final name = raw.trim();
    if (name.isNotEmpty && seen.add(name)) {
      result.add(name);
    }
  }
  return result;
}

List<int> _allocateProportional({
  required int targetTotal,
  required List<String> canonicalOrder,
  required Map<String, int> subtotals,
  required int itemsSubtotal,
}) {
  final shares = <int>[
    for (final name in canonicalOrder)
      (targetTotal * subtotals[name]! / itemsSubtotal).round(),
  ];
  if (shares.isEmpty) return shares;

  var diff = targetTotal - shares.fold<int>(0, (sum, v) => sum + v);
  if (diff == 0) return shares;

  final rankedIndices = List<int>.generate(canonicalOrder.length, (i) => i)
    ..sort((a, b) {
      final bySubtotal = subtotals[canonicalOrder[b]]!.compareTo(
        subtotals[canonicalOrder[a]]!,
      );
      return bySubtotal != 0 ? bySubtotal : a.compareTo(b);
    });

  if (diff > 0) {
    final top = rankedIndices.first;
    shares[top] += diff;
    return shares;
  }

  // Guard against negative individual share when adjusting downward on tiny totals.
  for (final idx in rankedIndices) {
    if (diff == 0) break;
    if (shares[idx] <= 0) continue;
    final deduct = (-diff) <= shares[idx] ? (-diff) : shares[idx];
    shares[idx] -= deduct;
    diff += deduct;
  }
  return shares;
}
