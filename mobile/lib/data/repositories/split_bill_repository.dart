import 'package:bonkuin/data/models/split_bill_history.dart';
import 'package:bonkuin/data/models/split_bill_model.dart';

abstract interface class SplitBillRepository {
  Future<SplitBillHistoryPage> fetchHistory({int? beforeId, int limit = 20});

  Future<SplitBillRecord> fetchById(int id);

  Future<SplitBillSaveResponse> saveSplitBill(
    SaveSplitBillInput input, {
    String? idempotencyKey,
    DateTime? spentAt,
  });
}
