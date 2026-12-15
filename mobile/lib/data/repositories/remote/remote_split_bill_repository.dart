import 'package:bonkuin/data/models/split_bill_history.dart';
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
  Future<SplitBillHistoryPage> fetchHistory({
    int? beforeId,
    int limit = 20,
  }) async {
    final response = await _apiClient.getJson(
      '/api/split-bills',
      queryParameters: {
        'limit': '$limit',
        if (beforeId != null) 'before_id': '$beforeId',
      },
    );
    return SplitBillHistoryPage.fromJson(response);
  }

  @override
  Future<SplitBillRecord> fetchById(int id) async {
    return SplitBillRecord.fromJson(
      await _apiClient.getJson('/api/split-bills/$id'),
    );
  }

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
