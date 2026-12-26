import 'dart:convert';
import 'dart:math';

import 'package:bonkuin/data/storage/pin_vault_data.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PinVaultException implements Exception {
  const PinVaultException(this.message, {this.retryAt});
  final String message;
  final DateTime? retryAt;
  @override
  String toString() => message;
}

class PinVaultRecord {
  PinVaultRecord(this.raw, this.fields);
  final String raw;
  final Map<String, dynamic> fields;
  DateTime? get retryAt => fields['retryAt'] == null
      ? null
      : DateTime.parse(fields['retryAt'] as String);
}

class OpenPinVault {
  OpenPinVault({required this.record, required this.data, required this.key});
  PinVaultRecord record;
  PinVaultData data;
  final SecretKey key;
}

Future<List<int>> _derivePinKey(Map<String, String> input) async {
  final algorithm = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 600000,
    bits: 256,
  );
  final key = await algorithm.deriveKey(
    secretKey: SecretKey(utf8.encode(input['pin']!)),
    nonce: base64Decode(input['salt']!),
  );
  return key.extractBytes();
}

/// A single secure-storage record makes every vault replacement atomic.
class PinVaultStorage {
  PinVaultStorage({required String apiBaseUrl, FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage(),
      _scope = apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  final FlutterSecureStorage _storage;
  final String _scope;
  final _cipher = AesGcm.with256bits();
  String get _key => 'bonkuin_pin_v1_${base64Url.encode(utf8.encode(_scope))}';
  List<int> get _aad => utf8.encode('bonkuin-pin-v1:$_scope');

  Future<String?> readRaw() => _storage.read(key: _key);

  PinVaultRecord _decode(String raw) {
    try {
      if (raw.length > 65536) throw const FormatException();
      final fields = jsonDecode(raw) as Map<String, dynamic>;
      if (fields['version'] != 1 ||
          fields['iterations'] != 600000 ||
          base64Decode(fields['salt'] as String).length != 16 ||
          base64Decode(fields['nonce'] as String).length != 12 ||
          base64Decode(fields['mac'] as String).length != 16 ||
          base64Decode(fields['cipherText'] as String).isEmpty ||
          fields['attempts'] is! int ||
          (fields['attempts'] as int) < 0 ||
          fields['blocks'] is! int ||
          (fields['blocks'] as int) < 0 ||
          (fields['previous'] != null && fields['previous'] is! String)) {
        throw const FormatException();
      }
      final record = PinVaultRecord(raw, fields);
      record.retryAt; // Validate the stored deadline, without treating corruption as absence.
      return record;
    } catch (_) {
      throw const PinVaultException(
        'Kunci lokal tidak dapat dibaca. Coba lagi atau pulihkan dengan kode pemulihan.',
      );
    }
  }

  Future<PinVaultRecord?> read() async {
    final raw = await readRaw();
    return raw == null ? null : _decode(raw);
  }

  Future<PinVaultRecord> _write(Map<String, dynamic> fields) async {
    final raw = jsonEncode(fields);
    final record = _decode(raw);
    await _storage.write(key: _key, value: raw);
    return record;
  }

  Future<OpenPinVault> create(
    String pin,
    PinVaultData data, {
    String? previous,
  }) async {
    if (!RegExp(r'^\d{6}$').hasMatch(pin))
      throw const PinVaultException('PIN harus terdiri dari 6 angka.');
    final random = Random.secure();
    final salt = base64Encode(List.generate(16, (_) => random.nextInt(256)));
    final key = SecretKey(
      await compute(_derivePinKey, {'pin': pin, 'salt': salt}),
    );
    final box = await _cipher.encrypt(
      utf8.encode(jsonEncode(data.toJson())),
      secretKey: key,
      aad: _aad,
    );
    final record = await _write({
      'version': 1,
      'iterations': 600000,
      'salt': salt,
      'nonce': base64Encode(box.nonce),
      'cipherText': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
      'attempts': 0,
      'blocks': 0,
      'retryAt': null,
      'previous': previous,
    });
    return OpenPinVault(record: record, data: data, key: key);
  }

  Future<OpenPinVault> unlock(String pin) async {
    if (!RegExp(r'^\d{6}$').hasMatch(pin))
      throw const PinVaultException('Masukkan PIN 6 angka.');
    final record = await read();
    if (record == null)
      throw const PinVaultException('PIN belum dibuat pada perangkat ini.');
    final retryAt = record.retryAt;
    if (retryAt != null && DateTime.now().isBefore(retryAt)) {
      throw PinVaultException(
        'Tunggu sebelum mencoba PIN kembali.',
        retryAt: retryAt,
      );
    }
    final fields = record.fields;
    final key = SecretKey(
      await compute(_derivePinKey, {
        'pin': pin,
        'salt': fields['salt'] as String,
      }),
    );
    late final List<int> plaintext;
    try {
      plaintext = await _cipher.decrypt(
        SecretBox(
          base64Decode(fields['cipherText'] as String),
          nonce: base64Decode(fields['nonce'] as String),
          mac: Mac(base64Decode(fields['mac'] as String)),
        ),
        secretKey: key,
        aad: _aad,
      );
    } on SecretBoxAuthenticationError {
      final attempts = (fields['attempts'] as int) + 1;
      var blocks = fields['blocks'] as int;
      DateTime? deadline;
      if (attempts >= 5) {
        blocks = min(blocks + 1, 10000);
        const delays = [30, 60, 300, 900];
        deadline = DateTime.now().add(
          Duration(seconds: delays[min(blocks - 1, delays.length - 1)]),
        );
      }
      await _write({
        ...fields,
        'attempts': attempts >= 5 ? 0 : attempts,
        'blocks': blocks,
        'retryAt': deadline?.toUtc().toIso8601String(),
      });
      throw PinVaultException(
        deadline == null
            ? 'PIN belum cocok. Coba lagi.'
            : 'Terlalu banyak PIN salah. Tunggu sebelum mencoba kembali.',
        retryAt: deadline,
      );
    }
    late final PinVaultData data;
    try {
      data = PinVaultData.fromJson(
        jsonDecode(utf8.decode(plaintext)) as Map<String, dynamic>,
      );
    } catch (_) {
      throw const PinVaultException(
        'Isi kunci lokal tidak valid. Gunakan kode pemulihan.',
      );
    }
    final reset = await _write({
      ...fields,
      'attempts': 0,
      'blocks': 0,
      'retryAt': null,
    });
    return OpenPinVault(record: reset, data: data, key: key);
  }

  Future<void> save(OpenPinVault opened, PinVaultData data) async {
    final box = await _cipher.encrypt(
      utf8.encode(jsonEncode(data.toJson())),
      secretKey: opened.key,
      aad: _aad,
    );
    final record = await _write({
      ...opened.record.fields,
      'nonce': base64Encode(box.nonce),
      'cipherText': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
      'previous': data.pending ? opened.record.fields['previous'] : null,
    });
    opened.record = record;
    opened.data = data;
  }

  Future<void> rollback(OpenPinVault opened) async {
    final previous = opened.record.fields['previous'] as String?;
    if (previous == null) {
      // A rejected first setup must not leave a PIN that looks activated.
      await _storage.delete(key: _key);
      return;
    }
    // Recovery may replace an unreadable record; retain its original bytes too.
    await _storage.write(key: _key, value: previous);
  }
}
