import 'package:bonkuin/data/models/user_model.dart';
import 'package:bonkuin/data/network/api_exception.dart';
import 'package:bonkuin/data/network/bonkuin_api_client.dart';
import 'package:bonkuin/data/storage/pin_vault.dart';
import 'package:bonkuin/data/storage/pin_vault_data.dart';
import 'package:bonkuin/data/storage/session_storage.dart';
import 'package:bonkuin/features/access/access_state.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class AccessController extends ChangeNotifier {
  AccessController({
    required String apiBaseUrl,
    required MemorySessionStorage session,
    SessionStorage? legacyStorage,
    http.Client? httpClient,
  }) : _vault = PinVaultStorage(apiBaseUrl: apiBaseUrl),
       _session = session,
       _legacy = legacyStorage ?? const SecureSessionStorage() {
    _api = BonkuinApiClient(
      baseUrl: apiBaseUrl,
      sessionStorage: _requestSession,
      httpClient: httpClient,
    );
  }

  final PinVaultStorage _vault;
  final MemorySessionStorage _session;
  final SessionStorage _legacy;
  final _requestSession = MemorySessionStorage();
  late final BonkuinApiClient _api;
  AccessMode mode = AccessMode.initializing;
  bool busy = false;
  String? error;
  DateTime? retryAt;
  UserModel? user;
  bool hasLegacySession = false;
  String? _legacyToken;
  OpenPinVault? _opened;
  int _epoch = 0;
  bool _disposed = false;
  String? get recoveryCode =>
      mode == AccessMode.recoveryCode ? _opened?.data.recoveryCode : null;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _perform(Future<void> Function(int epoch) action) async {
    if (busy || _disposed) return;
    busy = true;
    error = null;
    final epoch = _epoch;
    _notify();
    try {
      await action(epoch);
    } on PinVaultException catch (failure) {
      if (epoch == _epoch) {
        error = failure.message;
        retryAt = failure.retryAt;
      }
    } on ApiException catch (failure) {
      if (epoch == _epoch) {
        error = failure.statusCode == 404
            ? 'Backend PIN belum tersedia. Perbarui backend sebelum menghubungkan aplikasi.'
            : failure.message;
      }
    } catch (_) {
      if (epoch == _epoch) error = 'Kunci belum dapat diproses. Coba lagi; gunakan kode pemulihan bila perlu.';
    } finally {
      // Keep the mutex until all authorized writes finish. A lock cancels UI
      // admission, while an in-flight setup still preserves its durable result.
      if (epoch != _epoch && !_disposed) {
        _opened = null;
        try {
          final record = await _vault.read();
          retryAt = record?.retryAt;
          mode = record == null ? AccessMode.setup : AccessMode.locked;
        } catch (_) {
          mode = AccessMode.problem;
          error = 'Kunci lokal tidak dapat dibaca. Coba lagi atau gunakan kode pemulihan.';
        }
      }
      busy = false;
      _notify();
    }
  }

  Future<void> initialize() => _perform((epoch) async {
    mode = AccessMode.initializing;
    try {
      final record = await _vault.read();
      if (epoch != _epoch) return;
      if (record != null) {
        retryAt = record.retryAt;
        mode = AccessMode.locked;
        return;
      }
      final token = await _legacy.readToken();
      final legacyUser = await _legacy.readUser();
      if (epoch != _epoch) return;
      hasLegacySession =
          token != null && token.isNotEmpty && legacyUser != null;
      _legacyToken = hasLegacySession ? token : null;
      mode = AccessMode.setup;
    } catch (_) {
      if (epoch == _epoch) mode = AccessMode.problem;
      rethrow;
    }
  });

  void showRecovery() {
    if (busy) return;
    _epoch++;
    _opened = null;
    error = null;
    mode = AccessMode.recovery;
    _session.markLocked();
    _notify();
  }

  Future<void> returnToLock() => initialize();

  Future<void> createPin(String pin, {String? previousRecoveryCode}) =>
      _perform((epoch) async {
        if (await _vault.readRaw() != null) {
          mode = AccessMode.locked;
          throw const PinVaultException(
            'Kunci lokal sudah ada. Buka dengan PIN atau pilih pemulihan.',
          );
        }
        await _setup(
          pin,
          previousRecoveryCode,
          epoch,
          legacyToken: _legacyToken,
        );
      });

  Future<void> recover(String code, String newPin) =>
      _perform((epoch) => _setup(newPin, code, epoch));

  Future<void> _setup(
    String pin,
    String? code,
    int epoch, {
    String? legacyToken,
  }) async {
    if (!RegExp(r'^\d{6}$').hasMatch(pin))
      throw const PinVaultException('PIN harus terdiri dari 6 angka.');
    final previousCode = code == null || code.trim().isEmpty
        ? null
        : code.trim();
    if (previousCode != null && !isRecoveryCode(previousCode))
      throw const PinVaultException('Kode aktivasi/pemulihan belum valid.');
    if (previousCode == null && legacyToken == null)
      throw const PinVaultException(
        'Masukkan kode aktivasi/pemulihan untuk menghubungkan data pribadi.',
      );
    final previous = await _vault.readRaw();
    final opened = await _vault.create(
      pin,
      PinVaultData(
        accessId: randomAccessHex(16),
        recoveryCode: generateRecoveryCode(),
        previousRecoveryCode: previousCode,
        legacyToken: previousCode == null ? legacyToken : null,
      ),
      previous: previous,
    );
    if (epoch == _epoch) {
      retryAt = null;
      mode = AccessMode.locked;
    }
    await _provision(opened, pin);
    _admit(opened, epoch);
  }

  Future<void> _provision(OpenPinVault opened, String pin) async {
    final data = opened.data;
    final hadPriorAttempt = data.hasAttempted;
    await _vault.save(opened, data.markAttempted());
    if (data.legacyToken != null)
      await _requestSession.writeToken(data.legacyToken!);
    try {
      final response = await _api.postJson(
        '/api/access/setup',
        body: {
          'access_id': data.accessId,
          'pin': pin,
          'recovery_code': data.recoveryCode,
          if (data.previousRecoveryCode != null)
            'previous_recovery_code': data.previousRecoveryCode,
        },
        authenticated: data.legacyToken != null,
        invalidateSessionOnUnauthorized: false,
      );
      await _storeSession(opened, response);
      try {
        await _legacy.clear();
      } catch (_) {
        /* The server has already revoked this legacy token. */
      }
      _legacyToken = null;
      hasLegacySession = false;
    } on ApiException catch (failure) {
      if (!hadPriorAttempt &&
          const [400, 401, 403, 409].contains(failure.statusCode)) {
        await _vault.rollback(opened);
        final restored = await _vault.read();
        retryAt = restored?.retryAt;
        mode = restored == null ? AccessMode.setup : AccessMode.locked;
      }
      if (failure.code == 'ACCESS_INVALID') {
        throw ApiException(
          statusCode: failure.statusCode,
          code: failure.code,
          message: 'Kode aktivasi/pemulihan ini tidak berlaku. Gunakan kode pemulihan terbaru yang ditampilkan setelah setup atau pemulihan terakhir.',
        );
      }
      rethrow;
    } finally {
      await _requestSession.clear();
    }
  }

  Future<void> _storeSession(
    OpenPinVault opened,
    Map<String, dynamic> response,
  ) async {
    final token = response['token'];
    final profile = response['user'];
    final expires = response['expires_at'];
    if (token is! String ||
        token.isEmpty ||
        profile is! Map<String, dynamic> ||
        expires is! String) {
      throw const ApiException(
        message: 'Respons akses belum lengkap. Coba lagi dengan PIN yang sama.',
        statusCode: 200,
      );
    }
    final account = UserModel.fromJson(profile);
    final expiresAt = DateTime.tryParse(expires);
    if (account.id <= 0 || expiresAt == null)
      throw const ApiException(
        message: 'Respons akses tidak valid. Coba lagi.',
        statusCode: 200,
      );
    await _vault.save(
      opened,
      opened.data.withSession(
        user: account,
        token: token,
        expiresAt: expiresAt,
      ),
    );
  }

  Future<void> unlock(String pin) => _perform((epoch) async {
    final opened = await _vault.unlock(pin);
    retryAt = null;
    if (opened.data.pending) {
      await _provision(opened, pin);
    } else {
      try {
        final response = await _api.postJson(
          '/api/access/unlock',
          body: {'access_id': opened.data.accessId, 'pin': pin},
          authenticated: false,
          invalidateSessionOnUnauthorized: false,
        );
        await _storeSession(opened, response);
      } on ApiException catch (failure) {
        if (failure.code == 'ACCESS_INVALID') {
          throw ApiException(
            statusCode: failure.statusCode,
            code: failure.code,
            message: 'Akses HP ini tidak lagi cocok dengan server. Pilih Lupa PIN / Ganti HP dan gunakan kode pemulihan terbaru.',
          );
        }
        // HTTP rejection, malformed responses and storage errors never become
        // an offline admission. Only a transport failure can use a prior session.
        if (failure.statusCode != null ||
            !failure.isColdStartOrNetwork ||
            opened.data.user == null)
          rethrow;
      }
    }
    _admit(opened, epoch);
  });

  void _admit(OpenPinVault opened, int epoch) {
    if (epoch != _epoch || _disposed) return;
    retryAt = null;
    if (!opened.data.recoveryAcknowledged) {
      _opened = opened;
      mode = AccessMode.recoveryCode;
      return;
    }
    _session.setSession(opened.data.token!, opened.data.user!);
    user = opened.data.user;
    _opened = null;
    mode = AccessMode.unlocked;
  }

  Future<void> acknowledgeRecovery() => _perform((epoch) async {
    final opened = _opened;
    if (opened == null || opened.data.pending)
      throw const PinVaultException('Buka kembali dengan PIN terlebih dahulu.');
    await _vault.save(opened, opened.data.acknowledgeRecovery());
    _admit(opened, epoch);
  });

  void lock() {
    if (mode == AccessMode.initializing ||
        mode == AccessMode.setup && !busy ||
        mode == AccessMode.recovery && !busy)
      return;
    _epoch++;
    _session.markLocked();
    _opened = null;
    error = null;
    mode = AccessMode.locked;
    _notify();
  }

  void sessionExpired() {
    lock();
    error = 'Akses server berubah atau sesi berakhir. Masukkan PIN kembali; gunakan kode pemulihan jika diperlukan.';
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    _opened = null;
    _api.dispose();
    super.dispose();
  }
}
