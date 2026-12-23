import 'package:flutter/foundation.dart';

/// Runtime API endpoint configuration and cold-start-tolerant timeouts.
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'BONKUIN_API_URL',
    defaultValue: 'https://bonkuin.vercel.app',
  );

  static const Duration requestTimeout = Duration(seconds: 20);
  static const Duration healthWarmupTimeout = Duration(seconds: 15);

  static void validateBaseUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        (kReleaseMode && uri.scheme != 'https')) {
      throw const FormatException(
        'Alamat API tidak valid. Build rilis membutuhkan HTTPS.',
      );
    }
  }
}
