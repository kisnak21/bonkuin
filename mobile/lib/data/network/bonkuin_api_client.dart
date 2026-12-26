import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bonkuin/data/network/api_config.dart';
import 'package:bonkuin/data/network/api_exception.dart';
import 'package:bonkuin/data/storage/session_storage.dart';
import 'package:http/http.dart' as http;

/// Shared HTTP client for Bonkuin Vercel API with Bearer auth and cold-start handling.
class BonkuinApiClient {
  BonkuinApiClient({
    required this._sessionStorage,
    String baseUrl = ApiConfig.baseUrl,
    this._timeout = ApiConfig.requestTimeout,
    http.Client? httpClient,
    this.onUnauthorized,
    this.onAuthenticatedSuccess,
  }) : _baseUri = Uri.parse(_normalizeBaseUrl(baseUrl)),
       _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null;

  final SessionStorage _sessionStorage;
  final Uri _baseUri;
  final Duration _timeout;
  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final void Function()? onUnauthorized;
  final void Function()? onAuthenticatedSuccess;

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    ApiConfig.validateBaseUrl(trimmed);
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  /// Best-effort background health ping to wake Vercel + Neon compute early.
  Future<void> warmUpHealth() async {
    try {
      final uri = _buildUri('/api/health');
      await _httpClient
          .get(uri, headers: const {'accept': 'application/json'})
          .timeout(ApiConfig.healthWarmupTimeout);
    } catch (_) {
      // Warm-up failures are non-fatal; explicit user actions surface real errors.
    }
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) async {
    final response = await _send(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      authenticated: authenticated,
    );
    return _decodeJsonObject(response);
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    required Map<String, dynamic> body,
    bool authenticated = true,
    String? idempotencyKey,
    bool invalidateSessionOnUnauthorized = true,
  }) async {
    final response = await _send(
      method: 'POST',
      path: path,
      body: body,
      authenticated: authenticated,
      idempotencyKey: idempotencyKey,
      invalidateSessionOnUnauthorized: invalidateSessionOnUnauthorized,
    );
    return _decodeJsonObject(response);
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    required Map<String, dynamic> body,
  }) async {
    final response = await _send(
      method: 'PATCH',
      path: path,
      body: body,
      authenticated: true,
    );
    return _decodeJsonObject(response);
  }

  Future<void> delete(String path, {bool authenticated = true}) async {
    await _send(method: 'DELETE', path: path, authenticated: authenticated);
  }

  Future<http.Response> _send({
    required String method,
    required String path,
    Map<String, String>? queryParameters,
    Map<String, dynamic>? body,
    required bool authenticated,
    String? idempotencyKey,
    bool invalidateSessionOnUnauthorized = true,
  }) async {
    final headers = <String, String>{'accept': 'application/json'};
    String? requestToken;
    final memoryStorage = _sessionStorage;
    final requestGeneration = memoryStorage is MemorySessionStorage
        ? memoryStorage.generation
        : null;
    if (idempotencyKey != null) headers['idempotency-key'] = idempotencyKey;

    if (authenticated) {
      final token = await _sessionStorage.readToken();
      requestToken = token;
      if (token == null || token.isEmpty) {
        if (invalidateSessionOnUnauthorized) {
          await _expireSession(requestToken, requestGeneration);
        }
        throw const ApiException(
          statusCode: 401,
          code: 'UNAUTHORIZED',
          isUnauthorized: true,
          message: 'Sesi login telah berakhir. Silakan masuk kembali.',
        );
      }
      headers['authorization'] = 'Bearer $token';
    }

    String? encodedBody;
    if (body != null) {
      headers['content-type'] = 'application/json';
      encodedBody = jsonEncode(body);
    }

    final uri = _buildUri(path, queryParameters: queryParameters);
    late final http.Response response;
    try {
      final future = switch (method) {
        'GET' => _httpClient.get(uri, headers: headers),
        'POST' => _httpClient.post(uri, headers: headers, body: encodedBody),
        'PATCH' => _httpClient.patch(uri, headers: headers, body: encodedBody),
        'DELETE' => _httpClient.delete(uri, headers: headers),
        _ => throw ArgumentError.value(
          method,
          'method',
          'Unsupported HTTP method',
        ),
      };
      response = await future.timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        isColdStartOrNetwork: true,
        message: 'Server sedang bangun atau koneksi lambat. Coba ulang sebentar lagi.',
      );
    } on SocketException {
      throw const ApiException(
        isColdStartOrNetwork: true,
        message: 'Tidak dapat terhubung ke server. Periksa koneksi internet dan coba lagi.',
      );
    } on http.ClientException {
      throw const ApiException(
        isColdStartOrNetwork: true,
        message: 'Koneksi ke server terputus. Periksa internet lalu coba lagi.',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (authenticated) onAuthenticatedSuccess?.call();
      return response;
    }

    throw await _buildHttpError(
      response,
      authenticated: authenticated,
      invalidateSessionOnUnauthorized: invalidateSessionOnUnauthorized,
      requestToken: requestToken,
      requestGeneration: requestGeneration,
    );
  }

  Uri _buildUri(String path, {Map<String, String>? queryParameters}) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final joinedPath = '${_baseUri.path}$cleanPath';
    return _baseUri.replace(
      path: joinedPath,
      queryParameters: (queryParameters == null || queryParameters.isEmpty)
          ? null
          : queryParameters,
    );
  }

  Map<String, dynamic> _decodeJsonObject(http.Response response) {
    if (response.body.trim().isEmpty) {
      return const {};
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Handled uniformly below.
    }
    throw ApiException(
      statusCode: response.statusCode,
      message: 'Format respons server tidak dikenali.',
    );
  }

  Future<ApiException> _buildHttpError(
    http.Response response, {
    required bool authenticated,
    required bool invalidateSessionOnUnauthorized,
    required String? requestToken,
    required int? requestGeneration,
  }) async {
    String? errorCode;
    String? errorMessage;

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];
        if (error is Map<String, dynamic>) {
          errorCode = error['code'] as String?;
          errorMessage = error['message'] as String?;
        }
      }
    } catch (_) {
      // Fall back to status-based Indonesian message.
    }

    final status = response.statusCode;
    if (authenticated && status == 401) {
      if (invalidateSessionOnUnauthorized) {
        await _expireSession(requestToken, requestGeneration);
      }
      return const ApiException(
        statusCode: 401,
        code: 'UNAUTHORIZED',
        isUnauthorized: true,
        message: 'Sesi login telah berakhir. Silakan masuk kembali.',
      );
    }

    if (status == 502 || status == 503 || status == 504) {
      return ApiException(
        statusCode: status,
        code: errorCode ?? 'SERVICE_UNAVAILABLE',
        isColdStartOrNetwork: true,
        message: 'Database atau server sedang bangun dari mode hemat. Silakan tekan Coba Lagi.',
      );
    }

    final fallbackMessage = status >= 500
        ? 'Server mengalami gangguan sementara. Silakan coba lagi.'
        : 'Permintaan tidak dapat diproses.';

    return ApiException(
      statusCode: status,
      code: errorCode,
      message: (errorMessage != null && errorMessage.trim().isNotEmpty)
          ? errorMessage.trim()
          : fallbackMessage,
    );
  }

  Future<void> _expireSession(String? requestToken, int? generation) async {
    final storage = _sessionStorage;
    if (storage is MemorySessionStorage && generation != null) {
      if (!storage.clearIfCurrent(requestToken, generation)) return;
    } else {
      if (await storage.readToken() != requestToken) return;
      await storage.clear();
    }
    onUnauthorized?.call();
  }

  void dispose() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }
}
