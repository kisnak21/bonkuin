import 'package:bonkuin/data/models/split_bill_model.dart';

abstract interface class SplitBillRepository {
  Future<SplitBillSaveResponse> saveSplitBill(
    SaveSplitBillInput input, {
    String? idempotencyKey,
    DateTime? spentAt,
  });
}
