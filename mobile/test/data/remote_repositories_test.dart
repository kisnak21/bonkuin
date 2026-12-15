import 'dart:async';
import 'dart:convert';

import 'package:bonkuin/data/models/expense_model.dart';
import 'package:bonkuin/data/models/split_bill_model.dart';
import 'package:bonkuin/data/models/user_model.dart';
import 'package:bonkuin/data/network/bonkuin_api_client.dart';
import 'package:bonkuin/data/repositories/remote/remote_auth_repository.dart';
import 'package:bonkuin/data/repositories/remote/remote_expense_repository.dart';
import 'package:bonkuin/data/repositories/remote/remote_split_bill_repository.dart';
import 'package:bonkuin/data/storage/session_storage.dart';
import 'package:bonkuin/features/expense/cubit/add_expense_cubit.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_bloc.dart';
import 'package:bonkuin/features/split_bill/bloc/split_bill_event.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _MemorySessionStorage implements SessionStorage {
  String? token;
  UserModel? user;

  @override
  Future<void> clear() async {
    token = null;
    user = null;
  }

  @override
  Future<String?> readToken() async => token;

  @override
  Future<UserModel?> readUser() async => user;

  @override
  Future<void> writeToken(String value) async {
    token = value;
  }

  @override
  Future<void> writeUser(UserModel value) async {
    user = value;
  }
}

void main() {
  test(
    'expense retry after a lost response records one purchase across midnight',
    () async {
      final storage = _MemorySessionStorage()..token = 'test-token';
      final purchases = <Map<String, dynamic>>[];
      final savedByKey = <String, Map<String, dynamic>>{};
      final requests = <http.Request>[];
      var now = DateTime(2026, 12, 15, 23, 59);
      final client = BonkuinApiClient(
        sessionStorage: storage,
        httpClient: MockClient((request) async {
          requests.add(request);
          final key = request.headers['idempotency-key'];
          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          var saved = key == null ? null : savedByKey[key];
          if (saved == null) {
            saved = {
              'id': purchases.length + 1,
              ...payload,
              'source': 'manual',
            };
            purchases.add(saved);
            if (key != null) savedByKey[key] = saved;
          }
          if (requests.length == 1) {
            throw TimeoutException('Response lost after commit');
          }
          return http.Response(jsonEncode(saved), 201);
        }),
      );
      addTearDown(client.dispose);
      final cubit = AddExpenseCubit(
        expenseRepository: RemoteExpenseRepository(apiClient: client),
        clock: () => now,
      );
      addTearDown(cubit.close);
      cubit.appendDigit(5);
      expect(await cubit.submit(), isNull);
      now = DateTime(2026, 12, 16, 0, 1);
      cubit.selectDate(DateTime(2026, 12, 15));
      final created = await cubit.submit();
      expect(purchases, hasLength(1));
      expect(created?.spentAt, DateTime(2026, 12, 15));
      expect(requests[0].headers['idempotency-key'], isNotEmpty);
      expect(
        requests[1].headers['idempotency-key'],
        requests[0].headers['idempotency-key'],
      );
      expect(requests[1].body, requests[0].body);
      await cubit.submit();
      expect(purchases, hasLength(2));
      expect(
        requests[2].headers['idempotency-key'],
        isNot(requests[0].headers['idempotency-key']),
      );
    },
  );

  test(
    'split bill retry after a lost response reuses its key and body',
    () async {
      final storage = _MemorySessionStorage()..token = 'test-token';
      final savedByKey = <String, Map<String, dynamic>>{};
      final requests = <http.Request>[];
      var writes = 0;
      final client = BonkuinApiClient(
        sessionStorage: storage,
        httpClient: MockClient((request) async {
          requests.add(request);
          final key = request.headers['idempotency-key'];
          var saved = key == null ? null : savedByKey[key];
          if (saved == null) {
            writes++;
            saved = {
              'split_bill': {
                'id': writes,
                'title': 'Split Bill',
                'tax_percent': 0,
                'delivery_fee': 0,
                'items_subtotal': 30000,
                'total_tax': 0,
                'total_amount': 30000,
              },
              'per_person': [
                {
                  'name': 'Aku',
                  'subtotal': 15000,
                  'tax_share': 0,
                  'delivery_share': 0,
                  'total': 15000,
                },
                {
                  'name': 'Budi',
                  'subtotal': 15000,
                  'tax_share': 0,
                  'delivery_share': 0,
                  'total': 15000,
                },
              ],
              'saved_expense': null,
            };
            if (key != null) savedByKey[key] = saved;
          }
          if (requests.length == 1) {
            throw TimeoutException('Response lost after commit');
          }
          return http.Response(jsonEncode(saved), 201);
        }),
      );
      addTearDown(client.dispose);
      final bloc = SplitBillBloc(
        splitBillRepository: RemoteSplitBillRepository(apiClient: client),
      );
      addTearDown(bloc.close);
      bloc.add(
        SplitBillItemUpdated(id: bloc.state.items.first.id, price: 30000),
      );
      await bloc.stream.firstWhere(
        (state) => state.result.itemsSubtotal == 30000,
      );
      bloc.add(const SplitBillSubmitted());
      await bloc.stream.firstWhere((state) => state.errorMessage != null);
      bloc.add(const SplitBillSubmitted());
      await bloc.stream.firstWhere((state) => state.hasSavedCurrentDraft);
      expect(writes, 1);
      expect(requests[0].headers['idempotency-key'], isNotEmpty);
      expect(
        requests[1].headers['idempotency-key'],
        requests[0].headers['idempotency-key'],
      );
      expect(requests[1].body, requests[0].body);
      bloc.add(const SplitBillTitleChanged('Tagihan baru'));
      await bloc.stream.firstWhere((state) => state.title == 'Tagihan baru');
      bloc.add(const SplitBillSubmitted());
      await bloc.stream.firstWhere((state) => state.hasSavedCurrentDraft);
      expect(writes, 2);
    },
  );

  group('RemoteAuthRepository', () {
    test('login persists token and user cleanly, restores on currentUser, and clears on logout', () async {
      final storage = _MemorySessionStorage();
      final client = BonkuinApiClient(
        baseUrl: 'https://bonkuin.vercel.app',
        sessionStorage: storage,
        httpClient: MockClient((request) async {
          expect(request.url.path, '/api/login');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['email'], 'kresna@bonkuin.id');
          return http.Response(
            jsonEncode({
              'token': 'raw-token-abc',
              'user': {
                'id': 1,
                'name': 'Kresna',
                'email': 'kresna@bonkuin.id',
              },
            }),
            200,
          );
        }),
      );
      final repo = RemoteAuthRepository(
        apiClient: client,
        sessionStorage: storage,
      );

      expect(await repo.currentUser(), isNull);

      final user = await repo.login(
        email: '  kresna@bonkuin.id ',
        password: 'password123',
      );
      expect(
        user,
        const UserModel(id: 1, name: 'Kresna', email: 'kresna@bonkuin.id'),
      );
      expect(storage.token, 'raw-token-abc');
      expect(await repo.currentUser(), user);

      await repo.logout();
      expect(storage.token, isNull);
      expect(await repo.currentUser(), isNull);
    });

    test('currentUser returns null and clears stale user if token is missing', () async {
      final storage = _MemorySessionStorage()
        ..user = const UserModel(
          id: 1,
          name: 'Kresna',
          email: 'kresna@bonkuin.id',
        );
      final client = BonkuinApiClient(
        baseUrl: 'https://bonkuin.vercel.app',
        sessionStorage: storage,
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      );
      final repo = RemoteAuthRepository(
        apiClient: client,
        sessionStorage: storage,
      );

      expect(await repo.currentUser(), isNull);
      expect(storage.user, isNull);
    });
  });

  group('RemoteExpenseRepository', () {
    test('delete retry completes when the owned expense is already gone', () async {
      final storage = _MemorySessionStorage()..token = 'test-token';
      final client = BonkuinApiClient(
        sessionStorage: storage,
        httpClient: MockClient((_) async => http.Response(
          '{"error":{"code":"NOT_FOUND","message":"Pengeluaran tidak ditemukan."}}', 404,
        )),
      );
      addTearDown(client.dispose);
      await expectLater(RemoteExpenseRepository(apiClient: client).deleteExpense(7), completes);
    });

    test('updates an expense through authenticated PATCH and keeps its source', () async {
      final storage = _MemorySessionStorage()..token = 'test-token';
      final client = BonkuinApiClient(
        sessionStorage: storage,
        httpClient: MockClient((request) async {
          expect(request.method, 'PATCH');
          expect(request.url.path, '/api/expenses/7');
          expect(request.headers['authorization'], 'Bearer test-token');
          expect(jsonDecode(request.body), {
            'amount': 40000, 'category': 'Makan', 'note': null, 'spent_at': '2026-11-30',
          });
          return http.Response(jsonEncode({
            'id': 7, 'amount': 40000, 'category': 'Makan', 'note': null,
            'spent_at': '2026-11-30', 'source': 'split_bill',
          }), 200);
        }),
      );
      addTearDown(client.dispose);
      final updated = await RemoteExpenseRepository(apiClient: client).updateExpense(
        id: 7, amount: 40000, category: ExpenseCategory.makan, note: '', spentAt: DateTime(2026, 11, 30),
      );
      expect(updated.id, 7);
      expect(updated.source, ExpenseSource.splitBill);
      expect(updated.note, isNull);
      expect(updated.spentAt, DateTime(2026, 11, 30));
    });

    test('fetchByMonth, createExpense, and deleteExpense hit expected endpoints', () async {
      final storage = _MemorySessionStorage()..token = 'tok-123';
      final methods = <String>[];
      final client = BonkuinApiClient(
        baseUrl: 'https://bonkuin.vercel.app',
        sessionStorage: storage,
        httpClient: MockClient((request) async {
          methods.add('${request.method} ${request.url.path}${request.url.hasQuery ? '?${request.url.query}' : ''}');
          if (request.method == 'GET') {
            return http.Response(
              jsonEncode({
                'month': '2026-12',
                'month_total': 25000,
                'items': [
                  {
                    'id': 1,
                    'amount': 25000,
                    'category': 'Ngopi',
                    'note': 'Kopi susu',
                    'spent_at': '2026-12-13',
                    'source': 'manual',
                  },
                ],
              }),
              200,
            );
          }
          if (request.method == 'POST') {
            final payload = jsonDecode(request.body) as Map<String, dynamic>;
            expect(payload['spent_at'], '2026-12-13');
            return http.Response(
              jsonEncode({
                'id': 2,
                'amount': payload['amount'],
                'category': payload['category'],
                'note': payload['note'],
                'spent_at': payload['spent_at'],
                'source': 'manual',
              }),
              201,
            );
          }
          return http.Response('', 204);
        }),
      );
      final repo = RemoteExpenseRepository(apiClient: client);

      final items = await repo.fetchByMonth('2026-12');
      expect(items.length, 1);
      expect(items.first.category, ExpenseCategory.ngopi);

      final created = await repo.createExpense(
        amount: 30000,
        category: ExpenseCategory.makan,
        note: 'Nasi goreng',
        spentAt: DateTime(2026, 12, 13),
      );
      expect(created.id, 2);
      expect(created.amount, 30000);

      await repo.deleteExpense(2);
      expect(methods, [
        'GET /api/expenses?month=2026-12',
        'POST /api/expenses',
        'DELETE /api/expenses/2',
      ]);
    });
  });

  group('RemoteSplitBillRepository', () {
    test('saveSplitBill sends local spent_at and decodes response + savedExpense', () async {
      final storage = _MemorySessionStorage()..token = 'tok-123';
      final client = BonkuinApiClient(
        baseUrl: 'https://bonkuin.vercel.app',
        sessionStorage: storage,
        httpClient: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/split-bills');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['spent_at'], '2026-12-13');
          expect(body['save_my_share'], true);
          return http.Response(
            jsonEncode({
              'split_bill': {
                'id': 5,
                'title': 'Makan siang',
                'tax_percent': 10,
                'delivery_fee': 12000,
                'items_subtotal': 30000,
                'total_tax': 3000,
                'total_amount': 45000,
              },
              'per_person': [
                {
                  'name': 'Aku',
                  'subtotal': 15000,
                  'tax_share': 1500,
                  'delivery_share': 6000,
                  'total': 22500,
                },
                {
                  'name': 'Budi',
                  'subtotal': 15000,
                  'tax_share': 1500,
                  'delivery_share': 6000,
                  'total': 22500,
                },
              ],
              'saved_expense': {
                'id': 9,
                'amount': 22500,
                'category': 'Makan',
                'note': 'Makan siang',
                'spent_at': '2026-12-13',
                'source': 'split_bill',
              },
            }),
            201,
          );
        }),
      );
      final repo = RemoteSplitBillRepository(
        apiClient: client,
        clock: () => DateTime(2026, 12, 13, 23, 55),
      );

      final res = await repo.saveSplitBill(
        const SaveSplitBillInput(
          title: 'Makan siang',
          taxPercent: 10,
          deliveryFee: 12000,
          myName: 'Aku',
          saveMyShare: true,
          items: [
            SplitBillItemInput(
              id: '1',
              name: 'Ayam bakar',
              price: 30000,
              participants: ['Aku', 'Budi'],
            ),
          ],
        ),
      );

      expect(res.result.grandTotal, 45000);
      expect(res.savedExpense?.id, 9);
      expect(res.savedExpense?.source, ExpenseSource.splitBill);
    });
  });
}
