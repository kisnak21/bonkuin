import 'dart:async';
import 'dart:convert';

import 'package:bonkuin/app/app.dart';
import 'package:bonkuin/data/models/user_model.dart';
import 'package:bonkuin/data/repositories/fake/fake_auth_repository.dart';
import 'package:bonkuin/data/storage/session_storage.dart';
import 'package:bonkuin/features/auth/bloc/auth_bloc.dart';
import 'package:bonkuin/features/auth/bloc/auth_event.dart';
import 'package:bonkuin/features/auth/bloc/auth_state.dart';
import 'package:bonkuin/features/home/widgets/home_feedback_states.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

class _InMemorySessionStorage implements SessionStorage {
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
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  test('AuthBloc emits AuthUnauthenticated expiry message on AuthSessionExpired', () async {
    final fakeRepo = FakeAuthRepository(
      delay: Duration.zero,
      initialUser: const UserModel(
        id: 1,
        name: 'Kresna',
        email: 'kresna@bonkuin.id',
      ),
    );
    final bloc = AuthBloc(authRepository: fakeRepo);
    addTearDown(bloc.close);

    final states = <AuthState>[];
    final sub = bloc.stream.listen(states.add);
    addTearDown(sub.cancel);

    bloc.add(const AuthSessionExpired());
    await Future<void>.delayed(Duration.zero);

    expect(states, [
      const AuthUnauthenticated(
        errorMessage: 'Sesi login telah berakhir. Silakan masuk kembali.',
      ),
    ]);
    expect(await fakeRepo.currentUser(), isNull);
  });

  testWidgets('HomeLoadingCard displays cold-start guidance below loading label', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: HomeLoadingCard()),
      ),
    );

    expect(find.text('Memuat catatan bulan ini...'), findsOneWidget);
    expect(
      find.text('Koneksi pertama server mungkin butuh beberapa detik.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'BonkuinApp remote wiring handles warmUp, cold-start retries, expense/split-bill flows, and 401 pop to LoginScreen',
    (WidgetTester tester) async {
      final storage = _InMemorySessionStorage();
      var healthWarmups = 0;
      var failLoginOnce = true;
      var failExpenseListOnce = true;
      var failCreateExpenseOnce = true;
      var failSplitBillOnce = true;
      var forceExpiredToken = false;
      final serverExpenses = <Map<String, dynamic>>[];
      var nextId = 1;

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/api/health') {
          healthWarmups++;
          return http.Response('{"ok":true,"database":"connected"}', 200);
        }

        if (request.url.path == '/api/login') {
          if (failLoginOnce) {
            failLoginOnce = false;
            throw TimeoutException('cold start');
          }
          return http.Response(
            jsonEncode({
              'token': 'valid-token-123',
              'user': {
                'id': 1,
                'name': 'Kresna',
                'email': 'kresna@bonkuin.id',
              },
            }),
            200,
          );
        }

        if (forceExpiredToken ||
            request.headers['authorization'] != 'Bearer valid-token-123') {
          return http.Response(
            jsonEncode({
              'error': {
                'code': 'UNAUTHORIZED',
                'message': 'Sesi login tidak valid atau telah berakhir.',
              },
            }),
            401,
          );
        }

        if (request.url.path == '/api/expenses' && request.method == 'GET') {
          if (failExpenseListOnce) {
            failExpenseListOnce = false;
            return http.Response(
              jsonEncode({
                'error': {
                  'code': 'DB_UNAVAILABLE',
                  'message': 'Koneksi database belum tersedia.',
                },
              }),
              503,
            );
          }
          return http.Response(
            jsonEncode({
              'month': request.url.queryParameters['month'],
              'month_total': serverExpenses.fold<int>(
                0,
                (sum, item) => sum + (item['amount'] as int),
              ),
              'items': serverExpenses,
            }),
            200,
          );
        }

        if (request.url.path == '/api/expenses' && request.method == 'POST') {
          if (failCreateExpenseOnce) {
            failCreateExpenseOnce = false;
            throw TimeoutException('cold start on add expense');
          }
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final created = {
            'id': nextId++,
            'amount': body['amount'],
            'category': body['category'],
            'note': body['note'],
            'spent_at': body['spent_at'],
            'source': 'manual',
          };
          serverExpenses.add(created);
          return http.Response(jsonEncode(created), 201);
        }

        if (request.url.path == '/api/split-bills' && request.method == 'POST') {
          if (failSplitBillOnce) {
            failSplitBillOnce = false;
            throw TimeoutException('cold start on split bill');
          }
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final createdExpense = {
            'id': nextId++,
            'amount': 15000,
            'category': 'Makan',
            'note': 'Split Bill',
            'spent_at': body['spent_at'],
            'source': 'split_bill',
          };
          serverExpenses.add(createdExpense);
          return http.Response(
            jsonEncode({
              'split_bill': {
                'id': 1,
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
              'saved_expense': createdExpense,
            }),
            201,
          );
        }

        return http.Response('{}', 404);
      });

      await tester.pumpWidget(
        BonkuinApp(
          httpClient: mockHttp,
          sessionStorage: storage,
        ),
      );
      await tester.pumpAndSettle();

      // Startup health warm-up triggered automatically.
      expect(healthWarmups, 1);

      // 1. Login hits timeout once -> shows Coba Lagi -> tap Coba Lagi succeeds.
      await tester.tap(find.text('Isi akun demo'));
      await tester.pump();
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Coba Lagi'), findsOneWidget);
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      // 2. Home initial fetch hits 503 cold DB -> shows Muat Ulang -> tap Muat Ulang shows empty state.
      expect(find.text('Muat Ulang'), findsOneWidget);
      await tester.tap(find.text('Muat Ulang'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada catatan di bulan ini'), findsOneWidget);

      // 3. AddExpenseSheet timeout -> Coba Lagi -> succeeds.
      await tester.tap(find.text('Catat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2'));
      await tester.tap(find.text('5'));
      await tester.tap(find.text('000'));
      await tester.pump();
      await tester.tap(find.text('Simpan Pengeluaran'));
      await tester.pumpAndSettle();

      expect(find.text('Coba Lagi'), findsOneWidget);
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Rp 25.000'), findsWidgets);

      // 4. Open SplitBillScreen -> timeout on save -> Coba Lagi -> succeeds,
      // then trigger 401 session expiry on another submit and verify route pops to LoginScreen.
      await tester.tap(find.text('Split Bill'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('item-name-0')),
        'Ayam bakar',
      );
      await tester.enterText(
        find.byKey(const ValueKey('item-price-0')),
        '30000',
      );
      await tester.pump();
      await tester.tap(find.text('Simpan Porsiku'));
      await tester.pumpAndSettle();

      expect(find.text('Coba Lagi'), findsOneWidget);
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Kembali ke Beranda'), findsOneWidget);

      // Edit title so draft can re-submit while server token is revoked -> pops to LoginScreen.
      forceExpiredToken = true;
      await tester.enterText(find.byType(TextField).first, 'Tagihan baru');
      await tester.pump();
      await tester.tap(find.text('Simpan Porsiku'));
      await tester.pumpAndSettle();

      expect(find.text('Masuk'), findsOneWidget);
      expect(
        find.text('Sesi login telah berakhir. Silakan masuk kembali.'),
        findsOneWidget,
      );
      expect(storage.token, isNull);
    },
  );
}
