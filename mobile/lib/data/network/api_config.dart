/// Runtime API endpoint configuration and cold-start-tolerant timeouts.
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'BONKUIN_API_URL',
    defaultValue: 'https://bonkuin.vercel.app',
  );

  static const Duration requestTimeout = Duration(seconds: 20);
  static const Duration healthWarmupTimeout = Duration(seconds: 15);
}
