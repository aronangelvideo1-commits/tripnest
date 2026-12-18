/// Single error type surfaced by the remote layer so the UI can show a
/// friendly message and the sync engine can distinguish "offline" from
/// "server rejected the request".
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isNetwork;

  const ApiException(this.message, {this.statusCode, this.isNetwork = false});

  bool get isUnauthorized => statusCode == 401 || statusCode == 403;

  @override
  String toString() => 'ApiException($statusCode, network=$isNetwork): $message';
}
