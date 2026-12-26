import 'dart:convert';

import 'package:bonkuin/data/models/user_model.dart';
import 'package:bonkuin/data/storage/pin_vault_data.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DeviceConnectionException implements Exception {
  const DeviceConnectionException(this.message);
  final String message;
}

class DeviceConnection {
  const DeviceConnection({
    required this.accessId,
    required this.token,
    required this.recoveryCode,
    this.previousRecoveryCode,
    this.legacyToken,
    this.previousRaw,
    this.user,
    this.expiresAt,
    this.pending = true,
    this.hasAttempted = false,
    this.recoveryAcknowledged = false,
    this.needsConnection = false,
  });

  final String accessId;
  final String token;
  final String recoveryCode;
  final String? previousRecoveryCode;
  final String? legacyToken;
  final String? previousRaw;
  final UserModel? user;
  final DateTime? expiresAt;
  final bool pending;
  final bool hasAttempted;
  final bool recoveryAcknowledged;
  final bool needsConnection;

  factory DeviceConnection.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1) throw const FormatException();
    final record = DeviceConnection(
      accessId: json['accessId'] as String,
      token: json['token'] as String,
      recoveryCode: json['recoveryCode'] as String,
      previousRecoveryCode: json['previousRecoveryCode'] as String?,
      legacyToken: json['legacyToken'] as String?,
      previousRaw: json['previousRaw'] as String?,
      user: json['user'] == null
          ? null
          : UserModel.fromJson(json['user'] as Map<String, dynamic>),
      expiresAt: json['expiresAt'] == null
          ? null
          : DateTime.parse(json['expiresAt'] as String),
      pending: json['pending'] as bool,
      hasAttempted: json['hasAttempted'] as bool,
      recoveryAcknowledged: json['recoveryAcknowledged'] as bool,
      needsConnection: json['needsConnection'] as bool,
    );
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(record.accessId) ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(record.token) ||
        !isRecoveryCode(record.recoveryCode) ||
        (record.previousRecoveryCode != null &&
            !isRecoveryCode(record.previousRecoveryCode!)) ||
        (record.pending &&
            record.previousRecoveryCode == null &&
            (record.legacyToken == null || record.legacyToken!.isEmpty)) ||
        (!record.pending &&
            (record.user == null ||
                record.user!.id <= 0 ||
                record.expiresAt == null))) {
      throw const FormatException();
    }
    return record;
  }

  DeviceConnection markAttempted() =>
      DeviceConnection.fromJson({...toJson(), 'hasAttempted': true});

  DeviceConnection withSession(UserModel user, DateTime expiry) =>
      DeviceConnection(
        accessId: accessId,
        token: token,
        recoveryCode: recoveryCode,
        user: user,
        expiresAt: expiry,
        pending: false,
        recoveryAcknowledged: recoveryAcknowledged,
      );

  DeviceConnection acknowledgeRecovery() =>
      DeviceConnection.fromJson({...toJson(), 'recoveryAcknowledged': true});

  DeviceConnection requireConnection() =>
      DeviceConnection.fromJson({...toJson(), 'needsConnection': true});

  Map<String, dynamic> toJson() => {
    'version': 1,
    'accessId': accessId,
    'token': token,
    'recoveryCode': recoveryCode,
    'previousRecoveryCode': previousRecoveryCode,
    'legacyToken': legacyToken,
    'previousRaw': previousRaw,
    'user': user?.toJson(),
    'expiresAt': expiresAt?.toUtc().toIso8601String(),
    'pending': pending,
    'hasAttempted': hasAttempted,
    'recoveryAcknowledged': recoveryAcknowledged,
    'needsConnection': needsConnection,
  };
}

/// The OS-backed secure store owns the complete connection record atomically.
class DeviceConnectionStorage {
  DeviceConnectionStorage({
    required String apiBaseUrl,
    FlutterSecureStorage? storage,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _key =
           'bonkuin_device_v1_${base64Url.encode(utf8.encode(apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '')))}';

  final FlutterSecureStorage _storage;
  final String _key;
  static final Map<String, Future<void>> _writes = {};

  DeviceConnection _decode(String raw) {
    try {
      if (raw.length > 65536) throw const FormatException();
      return DeviceConnection.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      throw const DeviceConnectionException(
        'Koneksi HP belum dapat dibaca. Coba lagi atau hubungkan ulang dengan kode pemulihan.',
      );
    }
  }

  Future<String?> readRaw() async {
    await _writes[_key];
    return _storage.read(key: _key);
  }

  Future<DeviceConnection?> read() async {
    final raw = await readRaw();
    return raw == null ? null : _decode(raw);
  }

  Future<void> _write(DeviceConnection record) {
    final raw = jsonEncode(record.toJson());
    _decode(raw);
    return _storage.write(key: _key, value: raw);
  }

  Future<void> save(DeviceConnection record) => _enqueue(() => _write(record));

  Future<bool> replaceIfCurrent(String token, DeviceConnection record) =>
      _enqueue(() async {
        final raw = await _storage.read(key: _key);
        if (raw == null || _decode(raw).token != token) return false;
        await _write(record);
        return true;
      });

  Future<void> rollback(DeviceConnection attempted) => _enqueue(() async {
    final raw = await _storage.read(key: _key);
    if (raw == null || _decode(raw).token != attempted.token) return;
    if (attempted.previousRaw == null) {
      await _storage.delete(key: _key);
    } else {
      await _storage.write(key: _key, value: attempted.previousRaw!);
    }
  });

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    final previous = _writes[_key];
    final pending = previous == null
        ? operation()
        : previous.then((_) => operation());
    final settled = pending.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    _writes[_key] = settled;
    settled.whenComplete(() {
      if (identical(_writes[_key], settled)) _writes.remove(_key);
    });
    return pending;
  }
}
