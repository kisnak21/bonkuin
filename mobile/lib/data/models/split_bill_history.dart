import 'package:bonkuin/data/models/split_bill_model.dart';
import 'package:bonkuin/utils/split_calculator.dart';

class SplitBillSummary {
  const SplitBillSummary({
    required this.id,
    required this.title,
    required this.totalAmount,
    required this.createdAt,
  });

  final int id;
  final String title;
  final int totalAmount;
  final DateTime createdAt;

  factory SplitBillSummary.fromJson(Map<String, dynamic> json) =>
      SplitBillSummary(
        id: (json['id'] as num).toInt(),
        title: json['title'] as String,
        totalAmount: (json['total_amount'] as num).toInt(),
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      );
}

class SplitBillHistoryPage {
  const SplitBillHistoryPage({required this.items, this.nextBeforeId});

  final List<SplitBillSummary> items;
  final int? nextBeforeId;

  factory SplitBillHistoryPage.fromJson(Map<String, dynamic> json) =>
      SplitBillHistoryPage(
        items: List.unmodifiable(
          (json['items'] as List<dynamic>).map(
            (item) => SplitBillSummary.fromJson(item as Map<String, dynamic>),
          ),
        ),
        nextBeforeId: (json['next_before_id'] as num?)?.toInt(),
      );
}

class SplitBillRecord {
  const SplitBillRecord({
    required this.summary,
    required this.items,
    required this.result,
  });

  final SplitBillSummary summary;
  final List<SplitBillItemInput> items;
  final SplitCalcResult result;

  factory SplitBillRecord.fromJson(Map<String, dynamic> json) =>
      SplitBillRecord(
        summary: SplitBillSummary.fromJson(
          json['split_bill'] as Map<String, dynamic>,
        ),
        items: List.unmodifiable(
          (json['items'] as List<dynamic>).map((entry) {
            final item = entry as Map<String, dynamic>;
            return SplitBillItemInput(
              id: item['id'] as String,
              name: item['name'] as String,
              price: (item['price'] as num).toInt(),
              participants: List.unmodifiable(
                (item['participants'] as List<dynamic>).cast<String>(),
              ),
            );
          }),
        ),
        result: SplitBillSaveResponse.fromJson(json).result,
      );
}
