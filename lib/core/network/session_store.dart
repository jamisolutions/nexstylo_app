import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the backend session token (the JWT from the `token` cookie) lives.
abstract class SessionStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

/// Keychain / Keystore backed storage used in the real app.
class SecureSessionStore implements SessionStore {
  static const _key = 'nexstylo_session_token';
  final FlutterSecureStorage _storage;

  const SecureSessionStore([this._storage = const FlutterSecureStorage()]);

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String token) async {
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {}
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }
}

/// In-memory store for tests.
class MemorySessionStore implements SessionStore {
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}
