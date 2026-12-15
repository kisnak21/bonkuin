import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/network/api_exception.dart';
import 'package:bonkuin/data/network/bonkuin_api_client.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';

/// Production [ExpenseRepository] backed by Vercel `/api/expenses`.
class RemoteExpenseRepository implements ExpenseRepository {
  RemoteExpenseRepository({required this._apiClient});

  final BonkuinApiClient _apiClient;

  @override
  Future<List<ExpenseModel>> fetchByMonth(String yearMonth) async {
    final response = await _apiClient.getJson(
      '/api/expenses',
      queryParameters: {'month': yearMonth},
    );

    final rawItems = response['items'];
    if (rawItems is! List<dynamic>) {
      throw const ApiException(
        message: 'Format daftar pengeluaran dari server tidak valid.',
      );
    }

    final expenses = [
      for (final item in rawItems.cast<Map<String, dynamic>>())
        ExpenseModel.fromJson(item),
    ];
    return List.unmodifiable(expenses);
  }

  @override
  Future<ExpenseModel> createExpense({
    required int amount,
    required ExpenseCategory category,
    String? note,
    required DateTime spentAt,
    ExpenseSource source = ExpenseSource.manual,
    String? idempotencyKey,
  }) async {
    final response = await _apiClient.postJson(
      '/api/expenses',
      body: ExpenseModel.createPayload(
        amount: amount,
        category: category,
        note: note,
        spentAt: spentAt,
      ),
      idempotencyKey: idempotencyKey,
    );
    return ExpenseModel.fromJson(response);
  }

  @override
  Future<void> deleteExpense(int id) async {
    try {
      await _apiClient.delete('/api/expenses/$id');
    } on ApiException catch (error) {
      if (error.statusCode != 404 || error.code != 'NOT_FOUND') rethrow;
    }
  }

  @override
  Future<ExpenseModel> updateExpense({
    required int id,
    required int amount,
    required ExpenseCategory category,
    String? note,
    required DateTime spentAt,
  }) async {
    final response = await _apiClient.patchJson(
      '/api/expenses/$id',
      body: ExpenseModel.createPayload(
        amount: amount,
        category: category,
        note: note,
        spentAt: spentAt,
      ),
    );
    return ExpenseModel.fromJson(response);
  }
}
