import 'package:bonkuin/data/models/split_bill_model.dart';
import 'package:bonkuin/data/network/bonkuin_api_client.dart';
import 'package:bonkuin/data/repositories/split_bill_repository.dart';

/// Production [SplitBillRepository] backed by Vercel `/api/split-bills`.
class RemoteSplitBillRepository implements SplitBillRepository {
  RemoteSplitBillRepository({
    required this._apiClient,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final BonkuinApiClient _apiClient;
  final DateTime Function() _clock;

  @override
  Future<SplitBillSaveResponse> saveSplitBill(
    SaveSplitBillInput input, {
    String? idempotencyKey,
    DateTime? spentAt,
  }) async {
    final response = await _apiClient.postJson(
      '/api/split-bills',
      body: input.toApiJson(spentAt: spentAt ?? _clock()),
      idempotencyKey: idempotencyKey,
    );
    return SplitBillSaveResponse.fromJson(response);
  }
}
