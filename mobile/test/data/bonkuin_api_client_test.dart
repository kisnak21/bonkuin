import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bonkuin/data/models/user_model.dart';
import 'package:bonkuin/data/network/api_exception.dart';
import 'package:bonkuin/data/network/bonkuin_api_client.dart';
import 'package:bonkuin/data/storage/session_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _InMemorySessionStorage implements SessionStorage {
  _InMemorySessionStorage({this.token, this.user});

  String? token;
  UserModel? user;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String value) async {
    token = value;
  }

  @override
  Future<UserModel?> readUser() async => user;

  @override
  Future<void> writeUser(UserModel value) async {
    user = value;
  }

  @override
  Future<void> clear() async {
    token = null;
    user = null;
  }
}

void main() {
  group('BonkuinApiClient', () {
    test('sends Bearer token and query parameters on authenticated GET', () async {
      final storage = _InMemorySessionStorage(token: 'secret-token');
      late Uri capturedUri;
      late Map<String, String> capturedHeaders;

      final client = BonkuinApiClient(
        baseUrl: 'https://bonkuin.vercel.app',
        sessionStorage: storage,
        httpClient: MockClient((request) async {
          capturedUri = request.url;
          capturedHeaders = request.headers;
          return http.Response(
            jsonEncode({'month': '2026-12', 'month_total': 0, 'items': []}),
            200,
          );
        }),
      );

      final json = await client.getJson(
        '/api/expenses',
        queryParameters: {'month': '2026-12'},
      );

      expect(capturedUri.toString(), 'https://bonkuin.vercel.app/api/expenses?month=2026-12');
      expect(capturedHeaders['authorization'], 'Bearer secret-token');
      expect(capturedHeaders['accept'], 'application/json');
      expect(json['month'], '2026-12');
    });

    test('parses 204 response cleanly on DELETE', () async {
      final storage = _InMemorySessionStorage(token: 'tok');
      String? method;

      final client = BonkuinApiClient(
        baseUrl: 'https://bonkuin.vercel.app',
        sessionStorage: storage,
        httpClient: MockClient((request) async {
          method = request.method;
          return http.Response('', 204);
        }),
      );

      await client.delete('/api/expenses/42');
      expect(method, 'DELETE');
    });

    test('omits Authorization on unauthenticated POST and does not trigger onUnauthorized on 401 login', () async {
      final storage = _InMemorySessionStorage(token: 'existing');
      var unauthorizedCalls = 0;
      late Map<String, String> headers;

      final client = BonkuinApiClient(
        baseUrl: 'https://bonkuin.vercel.app',
        sessionStorage: storage,
        onUnauthorized: () => unauthorizedCalls++,
        httpClient: MockClient((request) async {
          headers = request.headers;
          return http.Response(
            jsonEncode({
              'error': {
                'code': 'INVALID_CREDENTIALS',
                'message': 'Email atau kata sandi salah.',
              },
            }),
            401,
          );
        }),
      );

      await expectLater(
        client.postJson(
          '/api/login',
          body: {'email': 'a@b.com', 'password': 'wrong'},
          authenticated: false,
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.message, 'message', 'Email atau kata sandi salah.')
              .having((e) => e.isUnauthorized, 'isUnauthorized', isFalse),
        ),
      );
      expect(headers.containsKey('authorization'), isFalse);
      expect(unauthorizedCalls, 0);
      expect(storage.token, 'existing');
    });

    test('clears session and invokes onUnauthorized when authenticated endpoint returns 401 or token is absent', () async {
      final storage = _InMemorySessionStorage(
        token: 'expired-token',
        user: const UserModel(id: 1, name: 'Kresna', email: 'kresna@bonkuin.id'),
      );
      var unauthorizedCalls = 0;

      final client = BonkuinApiClient(
        baseUrl: 'https://bonkuin.vercel.app',
        sessionStorage: storage,
        onUnauthorized: () => unauthorizedCalls++,
        httpClient: MockClient((_) async {
          return http.Response(
            jsonEncode({
              'error': {
                'code': 'UNAUTHORIZED',
                'message': 'Sesi login tidak valid atau telah berakhir.',
              },
            }),
            401,
          );
        }),
      );

      await expectLater(
        client.getJson('/api/expenses', queryParameters: {'month': '2026-12'}),
        throwsA(
          isA<ApiException>().having(
            (e) => e.isUnauthorized,
            'isUnauthorized',
            isTrue,
          ),
        ),
      );

      expect(storage.token, isNull);
      expect(storage.user, isNull);
      expect(unauthorizedCalls, 1);

      await expectLater(
        client.getJson('/api/expenses', queryParameters: {'month': '2026-12'}),
        throwsA(
          isA<ApiException>().having(
            (e) => e.isUnauthorized,
            'isUnauthorized',
            isTrue,
          ),
        ),
      );
      expect(unauthorizedCalls, 2);
    });

    test('maps TimeoutException, SocketException, and 503 to cold-start retryable ApiException', () async {
      final storage = _InMemorySessionStorage(token: 'tok');

      final timeoutClient = BonkuinApiClient(
        baseUrl: 'https://bonkuin.vercel.app',
        sessionStorage: storage,
        httpClient: MockClient((_) async => throw TimeoutException('slow')),
      );
      await expectLater(
        timeoutClient.getJson('/api/expenses', queryParameters: {'month': '2026-12'}),
        throwsA(
          isA<ApiException>().having(
            (e) => e.isColdStartOrNetwork,
            'isColdStartOrNetwork',
            isTrue,
          ),
        ),
      );

      final socketClient = BonkuinApiClient(
        baseUrl: 'https://bonkuin.vercel.app',
        sessionStorage: storage,
        httpClient: MockClient((_) async => throw const SocketException('offline')),
      );
      await expectLater(
        socketClient.getJson('/api/expenses', queryParameters: {'month': '2026-12'}),
        throwsA(
          isA<ApiException>().having(
            (e) => e.isColdStartOrNetwork,
            'isColdStartOrNetwork',
            isTrue,
          ),
        ),
      );

      final coldDbClient = BonkuinApiClient(
        baseUrl: 'https://bonkuin.vercel.app',
        sessionStorage: storage,
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': {
                'code': 'DB_UNAVAILABLE',
                'message': 'Koneksi database belum tersedia.',
              },
            }),
            503,
          ),
        ),
      );
      await expectLater(
        coldDbClient.getJson('/api/expenses', queryParameters: {'month': '2026-12'}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 503)
              .having((e) => e.isColdStartOrNetwork, 'isColdStartOrNetwork', isTrue),
        ),
      );
    });

    test('warmUpHealth hits /api/health silently even when offline', () async {
      final storage = _InMemorySessionStorage();
      var hitHealth = false;

      final okClient = BonkuinApiClient(
        baseUrl: 'https://bonkuin.vercel.app',
        sessionStorage: storage,
        httpClient: MockClient((request) async {
          hitHealth = request.url.path == '/api/health';
          return http.Response('{"ok":true}', 200);
        }),
      );
      await okClient.warmUpHealth();
      expect(hitHealth, isTrue);

      final failingClient = BonkuinApiClient(
        baseUrl: 'https://bonkuin.vercel.app',
        sessionStorage: storage,
        httpClient: MockClient((_) async => throw const SocketException('down')),
      );
      await expectLater(failingClient.warmUpHealth(), completes);
    });
  });
}
