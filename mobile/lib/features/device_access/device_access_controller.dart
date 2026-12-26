import 'dart:async';

import 'package:bonkuin/data/models/user_model.dart';
import 'package:bonkuin/data/network/api_exception.dart';
import 'package:bonkuin/data/network/bonkuin_api_client.dart';
import 'package:bonkuin/data/storage/device_connection_storage.dart';
import 'package:bonkuin/data/storage/pin_vault_data.dart';
import 'package:bonkuin/data/storage/session_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

enum DeviceAccessMode { loading, connect, recoveryCode, ready, problem }

class DeviceAccessController extends ChangeNotifier {
  DeviceAccessController({
    required String apiBaseUrl,
    required MemorySessionStorage session,
    SessionStorage? legacyStorage,
    http.Client? httpClient,
  }) : _storage = DeviceConnectionStorage(apiBaseUrl: apiBaseUrl),
       _session = session,
       _legacy = legacyStorage ?? const SecureSessionStorage() {
    _api = BonkuinApiClient(
      baseUrl: apiBaseUrl,
      sessionStorage: _requestSession,
      httpClient: httpClient,
    );
    _refreshApi = BonkuinApiClient(
      baseUrl: apiBaseUrl,
      sessionStorage: _refreshSession,
      httpClient: httpClient,
    );
  }

  final DeviceConnectionStorage _storage;
  final MemorySessionStorage _session;
  final SessionStorage _legacy;
  final _requestSession = MemorySessionStorage();
  final _refreshSession = MemorySessionStorage();
  late final BonkuinApiClient _api;
  late final BonkuinApiClient _refreshApi;
  DeviceConnection? _connection;
  DeviceAccessMode mode = DeviceAccessMode.loading;
  bool busy = false;
  bool _disposed = false;
  bool _refreshing = false;
  int _epoch = 0;
  String? error;
  UserModel? user;

  bool get hasPendingConnection => _connection?.pending == true;
  String? get recoveryCode =>
      mode == DeviceAccessMode.recoveryCode ? _connection?.recoveryCode : null;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _perform(Future<void> Function(int epoch) action) async {
    if (busy || _disposed) return;
    busy = true;
    error = null;
    final epoch = ++_epoch;
    _notify();
    try {
      await action(epoch);
    } on DeviceConnectionException catch (failure) {
      if (epoch == _epoch) error = failure.message;
    } on ApiException catch (failure) {
      if (epoch == _epoch) {
        error = failure.statusCode == 404
            ? 'Backend koneksi otomatis belum tersedia. Deploy backend terbaru, lalu coba lagi.'
            : failure.statusCode == 401
            ? 'Kode atau akses sebelumnya sudah tidak berlaku. Gunakan kode pemulihan terbaru yang masih aktif.'
            : failure.message;
      }
    } catch (_) {
      if (epoch == _epoch) {
        error = 'Koneksi HP belum dapat disimpan. Coba lagi; data server tetap tersimpan.';
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> initialize() => _perform((epoch) async {
    mode = DeviceAccessMode.loading;
    try {
      _connection = await _storage.read();
    } catch (_) {
      mode = DeviceAccessMode.problem;
      rethrow;
    }
    if (_disposed || epoch != _epoch) return;
    final record = _connection;
    if (record != null) {
      mode = DeviceAccessMode.connect;
      if (record.pending) {
        await _provision(record);
      }
      _admit(epoch);
      return;
    }
    mode = DeviceAccessMode.connect;
    final legacyToken = await _legacy.readToken();
    final legacyUser = await _legacy.readUser();
    if (legacyToken != null && legacyToken.isNotEmpty && legacyUser != null) {
      await _beginConnection(epoch, legacyToken: legacyToken);
    }
  });

  Future<void> connect(String code) => _perform((epoch) async {
    if (!isRecoveryCode(code.trim())) {
      throw const DeviceConnectionException(
        'Salin kode aktivasi/pemulihan yang lengkap.',
      );
    }
    await _beginConnection(epoch, previousCode: code.trim());
  });

  Future<void> _beginConnection(
    int epoch, {
    String? previousCode,
    String? legacyToken,
  }) async {
    _session.markLocked();
    final record = DeviceConnection(
      accessId: randomAccessHex(16),
      token: randomAccessHex(32),
      recoveryCode: generateRecoveryCode(),
      previousRecoveryCode: previousCode,
      legacyToken: legacyToken,
      previousRaw: await _storage.readRaw(),
    );
    await _storage.save(record);
    _connection = record;
    mode = DeviceAccessMode.connect;
    await _provision(record);
    _admit(epoch);
  }

  Future<void> retryPending() => _perform((epoch) async {
    final record = _connection;
    if (record == null || !record.pending) return;
    await _provision(record);
    _admit(epoch);
  });

  Future<void> _provision(DeviceConnection record) async {
    final attempted = record.markAttempted();
    if (!await _storage.replaceIfCurrent(record.token, attempted)) {
      throw const DeviceConnectionException(
        'Koneksi berubah. Tutup lalu buka kembali aplikasi.',
      );
    }
    _connection = attempted;
    if (record.legacyToken != null) {
      await _requestSession.writeToken(record.legacyToken!);
    }
    try {
      final response = await _api.postJson(
        '/api/access/device/setup',
        body: {
          'access_id': record.accessId,
          'device_token': record.token,
          'recovery_code': record.recoveryCode,
          if (record.previousRecoveryCode != null)
            'previous_recovery_code': record.previousRecoveryCode,
        },
        authenticated: record.legacyToken != null,
        invalidateSessionOnUnauthorized: false,
      );
      final connected = _sessionResponse(attempted, response);
      if (!await _storage.replaceIfCurrent(record.token, connected)) {
        throw const DeviceConnectionException(
          'Koneksi berubah. Tutup lalu buka kembali aplikasi.',
        );
      }
      _connection = connected;
      try {
        await _legacy.clear();
      } catch (_) {
        // Pairing has already revoked the old server session.
      }
    } on ApiException catch (failure) {
      if (!record.hasAttempted &&
          const [400, 401, 403, 409].contains(failure.statusCode)) {
        await _storage.rollback(record);
        _connection = await _storage.read();
      }
      rethrow;
    } finally {
      await _requestSession.clear();
    }
  }

  DeviceConnection _sessionResponse(
    DeviceConnection record,
    Map<String, dynamic> response,
  ) {
    final token = response['token'];
    final profile = response['user'];
    final expiry = response['expires_at'];
    if (token != record.token ||
        profile is! Map<String, dynamic> ||
        expiry is! String) {
      throw const ApiException(
        message: 'Respons koneksi belum lengkap. Tekan Coba hubungkan lagi.',
        statusCode: 200,
      );
    }
    final account = UserModel.fromJson(profile);
    final expiresAt = DateTime.tryParse(expiry);
    if (account.id <= 0 ||
        expiresAt == null ||
        (record.user != null && record.user!.id != account.id)) {
      throw const ApiException(
        message: 'Respons koneksi tidak sesuai. Coba lagi.',
        statusCode: 200,
      );
    }
    return record.withSession(account, expiresAt);
  }

  void _admit(int epoch) {
    final record = _connection;
    if (_disposed || epoch != _epoch || record == null || record.pending)
      return;
    if (record.needsConnection) {
      mode = DeviceAccessMode.connect;
      return;
    }
    if (!record.recoveryAcknowledged) {
      mode = DeviceAccessMode.recoveryCode;
      return;
    }
    _session.setSession(record.token, record.user!);
    user = record.user;
    mode = DeviceAccessMode.ready;
    unawaited(_refreshIfNeeded(record, epoch));
  }

  Future<void> acknowledgeRecovery() => _perform((epoch) async {
    final record = _connection;
    if (record == null || record.pending || record.needsConnection) return;
    final acknowledged = record.acknowledgeRecovery();
    if (!await _storage.replaceIfCurrent(record.token, acknowledged)) {
      throw const DeviceConnectionException(
        'Koneksi berubah. Buka kembali aplikasi.',
      );
    }
    _connection = acknowledged;
    _admit(epoch);
  });

  Future<void> _refreshIfNeeded(DeviceConnection record, int epoch) async {
    if (_refreshing ||
        record.expiresAt!.isAfter(DateTime.now().add(const Duration(days: 30))))
      return;
    _refreshing = true;
    try {
      _refreshSession.setSession(record.token, record.user!);
      final response = await _refreshApi.postJson(
        '/api/access/device/refresh',
        body: const {},
        invalidateSessionOnUnauthorized: false,
      );
      if (_disposed || epoch != _epoch) return;
      final updated = _sessionResponse(record, response);
      final applied = await _storage.replaceIfCurrent(record.token, updated);
      if (applied && !_disposed && epoch == _epoch) _connection = updated;
    } on ApiException catch (failure) {
      if (failure.statusCode == 401 && !_disposed && epoch == _epoch) {
        sessionUnavailable();
      }
    } catch (_) {
      // Existing local entry remains usable; API failures surface with the data.
    } finally {
      _refreshing = false;
      await _refreshSession.clear();
    }
  }

  void refreshInBackground() {
    final record = _connection;
    if (_disposed || busy || mode != DeviceAccessMode.ready || record == null) {
      return;
    }
    unawaited(_refreshIfNeeded(record, _epoch));
  }

  void sessionUnavailable() {
    if (_disposed || mode != DeviceAccessMode.ready) return;
    _epoch++;
    _session.markLocked();
    unawaited(_session.clear());
    final record = _connection;
    if (record != null && !record.pending) {
      final disconnected = record.requireConnection();
      _connection = disconnected;
      unawaited(
        _storage
            .replaceIfCurrent(record.token, disconnected)
            .then<void>((_) {}, onError: (Object _, StackTrace _) {}),
      );
    }
    mode = DeviceAccessMode.connect;
    error = 'Koneksi HP dicabut atau sudah berakhir. Hubungkan kembali memakai kode pemulihan terbaru.';
    _notify();
  }

  void showConnection() {
    if (busy) return;
    error = null;
    mode = DeviceAccessMode.connect;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    _api.dispose();
    _refreshApi.dispose();
    super.dispose();
  }
}
