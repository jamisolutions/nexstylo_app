import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import 'api_exception.dart';
import 'session_store.dart';

/// A successful (2xx) response. [body] is the decoded JSON (Map / List /
/// String / num / null).
class ApiResponse {
  final int statusCode;
  final dynamic body;
  const ApiResponse(this.statusCode, this.body);

  /// The JSON body as a map (empty when the body is not an object).
  Map<String, dynamic> get map =>
      body is Map ? Map<String, dynamic>.from(body as Map) : const {};

  /// The `data` list of the backend list envelope
  /// `{success, count, pagination?, data: [...]}`.
  List<dynamic> get list {
    final b = body;
    if (b is List) return b;
    if (b is Map && b['data'] is List) return b['data'] as List;
    return const [];
  }
}

/// HTTP client for the NEXSTYLO backend.
///
/// The backend authenticates with an **httpOnly cookie named `token`** (a JWT)
/// rather than a Bearer header, and login responses only carry it in
/// `Set-Cookie`. This client captures that cookie from any response, keeps it
/// in a [SessionStore] and replays it as `Cookie: token=<jwt>` on every call.
///
/// The backend is the source of truth: this class adapts to its conventions
/// (inconsistent `{message}` / `{error}` error bodies, list envelope, ...).
class ApiClient {
  ApiClient({http.Client? client, SessionStore? store, String? baseUrl})
    : _http = client ?? http.Client(),
      _store = store ?? const SecureSessionStore(),
      _baseUrl = _normaliseBase(baseUrl ?? AppConfig.apiBaseUrl);

  /// Shared instance used by the providers.
  static ApiClient instance = ApiClient();

  static const Duration timeout = Duration(seconds: 30);

  final http.Client _http;
  final SessionStore _store;
  final String _baseUrl;
  String? _token;

  /// Called after an authenticated request is rejected (401/403): the session
  /// has already been cleared.
  void Function()? onSessionExpired;

  bool get hasSession => _token != null && _token!.isNotEmpty;

  static String _normaliseBase(String url) => url.endsWith('/') ? url : '$url/';

  /// Loads the persisted session. Call once at startup.
  Future<void> init() async {
    _token = await _store.read();
  }

  Future<void> clearSession() async {
    _token = null;
    await _store.clear();
  }

  // ---- Verbs ---------------------------------------------------------------

  Future<ApiResponse> get(String path, {Map<String, dynamic>? query}) =>
      _send('GET', path, query: query);

  Future<ApiResponse> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
  }) => _send('POST', path, body: body, query: query);

  Future<ApiResponse> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  Future<ApiResponse> delete(String path, {Object? body}) =>
      _send('DELETE', path, body: body);

  /// `multipart/form-data` POST/PUT (used for profile photo, support images,
  /// registration). [files] maps field name → file path.
  Future<ApiResponse> multipart(
    String path, {
    String method = 'POST',
    Map<String, String> fields = const {},
    Map<String, String> files = const {},
    List<MapEntry<String, String>> fileList = const [],
  }) => _send(method, path, fields: fields, files: files, fileList: fileList);

  // ---- Core ----------------------------------------------------------------

  Uri _uri(String path, Map<String, dynamic>? query) {
    final clean = path.startsWith('/') ? path.substring(1) : path;
    final q = <String, String>{
      for (final e in (query ?? const {}).entries)
        if (e.value != null) e.key: '${e.value}',
    };
    return Uri.parse(
      '$_baseUrl$clean',
    ).replace(queryParameters: q.isEmpty ? null : q);
  }

  Future<ApiResponse> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    Map<String, String>? fields,
    Map<String, String>? files,
    List<MapEntry<String, String>>? fileList,
  }) async {
    final uri = _uri(path, query);
    final hadSession = hasSession;
    final headers = <String, String>{
      'Accept': 'application/json',
      if (hadSession) 'Cookie': 'token=$_token',
    };

    try {
      final http.Response res;
      if (fields != null) {
        final req = http.MultipartRequest(method, uri)
          ..headers.addAll(headers)
          ..fields.addAll(fields);
        for (final f in (files ?? const <String, String>{}).entries) {
          req.files.add(await http.MultipartFile.fromPath(f.key, f.value));
        }
        // Several files under one field name (e.g. `images` x3).
        for (final f in fileList ?? const <MapEntry<String, String>>[]) {
          req.files.add(await http.MultipartFile.fromPath(f.key, f.value));
        }
        res = await http.Response.fromStream(
          await _http.send(req).timeout(timeout),
        );
      } else {
        if (body != null) headers['Content-Type'] = 'application/json';
        final encoded = body == null ? null : jsonEncode(body);
        final req = http.Request(method, uri)..headers.addAll(headers);
        if (encoded != null) req.body = encoded;
        res = await http.Response.fromStream(
          await _http.send(req).timeout(timeout),
        );
      }

      await _captureCookie(res);
      final decoded = _decode(res);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return ApiResponse(res.statusCode, decoded);
      }

      // 401 = no cookie, 403 "Invalid token" = bad/expired JWT. Other 403s
      // are business rules (e.g. "review only after 7 days of delivery") and
      // must NOT sign the customer out.
      final unauthorized =
          res.statusCode == 401 ||
          (res.statusCode == 403 &&
              decoded is Map &&
              decoded['message'] == 'Invalid token');
      if (unauthorized && hadSession) {
        await clearSession();
        onSessionExpired?.call();
      }
      throw ApiException(
        _messageFor(res.statusCode, decoded, unauthorized: unauthorized),
        statusCode: res.statusCode,
        body: decoded,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'The server took too long to respond. Please try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        'No internet connection or the server is unreachable. '
        'Please try again.',
      );
    }
  }

  dynamic _decode(http.Response res) {
    if (res.bodyBytes.isEmpty) return null;
    final text = utf8.decode(res.bodyBytes, allowMalformed: true);
    try {
      return jsonDecode(text);
    } catch (_) {
      return text;
    }
  }

  /// Backend error bodies are inconsistent: `{message}`, `{error}`,
  /// `{success:false, message}`, or even a raw error object / plain text.
  static String _messageFor(
    int status,
    dynamic body, {
    required bool unauthorized,
  }) {
    if (body is Map) {
      for (final key in const ['message', 'error']) {
        final v = body[key];
        if (v is String && v.trim().isNotEmpty) return v.trim();
      }
    } else if (body is String &&
        body.trim().isNotEmpty &&
        body.length < 200 &&
        !body.trimLeft().startsWith('<')) {
      return body.trim();
    }
    if (unauthorized) return 'Please sign in to continue.';
    if (status == 429) {
      return 'Too many attempts. Please try again in a few minutes.';
    }
    if (status >= 500) return 'Something went wrong on our side. Please retry.';
    return 'Request failed ($status).';
  }

  // The `token` cookie arrives in `Set-Cookie` (multiple cookies are joined by
  // ", " and `Expires` also contains a comma, so anchor on the cookie name).
  static final RegExp _tokenCookie = RegExp(r'(?:^|,\s*)token=([^;]*)');

  Future<void> _captureCookie(http.Response res) async {
    final header = res.headers['set-cookie'];
    if (header == null) return;
    final match = _tokenCookie.firstMatch(header);
    if (match == null) return;
    final value = match.group(1) ?? '';
    if (value.isEmpty) {
      await clearSession(); // logout: cookie cleared by the server
    } else {
      _token = value;
      await _store.write(value);
    }
  }
}
