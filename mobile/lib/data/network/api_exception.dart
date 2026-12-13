/// User-facing exception thrown by HTTP repositories with cold-start & auth metadata.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.isColdStartOrNetwork = false,
    this.isUnauthorized = false,
  });

  final String message;
  final int? statusCode;
  final String? code;
  final bool isColdStartOrNetwork;
  final bool isUnauthorized;

  @override
  String toString() => message;
}
