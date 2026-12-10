/// A failed API call, with a message that is safe to show to the user.
class ApiException implements Exception {
  final String message;

  /// HTTP status, or null when the request never got a response
  /// (offline, timeout, DNS, ...).
  final int? statusCode;

  /// Decoded JSON error body, when the server sent one (some endpoints put
  /// extra fields in it, e.g. `serviceable: false`).
  final dynamic body;

  const ApiException(this.message, {this.statusCode, this.body});

  bool get isNetwork => statusCode == null;

  /// 401, or 403 "Invalid token" (a business-rule 403 is not auth failure).
  bool get isUnauthorized =>
      statusCode == 401 || (statusCode == 403 && message == 'Invalid token');

  @override
  String toString() => message;
}
