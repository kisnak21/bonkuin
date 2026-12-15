import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypted local data scoped to one account and API environment.
class UserDataStorage {
  UserDataStorage({
    required int userId,
    required String apiBaseUrl,
    this._storage = const FlutterSecureStorage(),
  }) : _prefix =
           'bonkuin_local_v1:${Uri.encodeComponent(apiBaseUrl.trim().replaceFirst(RegExp(r'/$'), ''))}:$userId:';

  final FlutterSecureStorage _storage;
  final String _prefix;
  static final Map<String, Future<void>> _writes = {};

  Future<Map<String, dynamic>?> read(String key) async {
    await _writes[_prefix];
    final raw = await _storage.read(key: '$_prefix$key');
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  Future<void> write(String key, Map<String, dynamic> data) {
    final encoded = jsonEncode(data);
    return _enqueue(() => _storage.write(key: '$_prefix$key', value: encoded));
  }

  /// Updates one record without allowing another local write to interleave.
  Future<void> update(
    String key,
    Map<String, dynamic>? Function(Map<String, dynamic>?) change,
  ) => _enqueue(() async {
    final raw = await _storage.read(key: '$_prefix$key');
    final current = raw == null
        ? null
        : jsonDecode(raw) as Map<String, dynamic>;
    final next = change(current);
    if (next == null) {
      await _storage.delete(key: '$_prefix$key');
    } else {
      await _storage.write(key: '$_prefix$key', value: jsonEncode(next));
    }
  });

  Future<void> _enqueue(Future<void> Function() operation) {
    final previous = _writes[_prefix];
    final pending = previous == null
        ? operation()
        : previous.then((_) => operation());
    final settled = pending.catchError((Object _) {});
    _writes[_prefix] = settled;
    settled.whenComplete(() {
      if (identical(_writes[_prefix], settled)) _writes.remove(_prefix);
    });
    return pending;
  }

  Future<void> flush() async => _writes[_prefix];
}
