import 'dart:math';

/// Identifies one intentional save across retries without merging new purchases.
String createIdempotencyKey() {
  final random = Random.secure();
  final bytes = List<int>.generate(32, (_) => random.nextInt(256));
  return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
}
