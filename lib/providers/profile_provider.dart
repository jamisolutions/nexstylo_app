import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/utils/media_url.dart';
import '../data/mock_user.dart';
import '../models/user_model.dart';
import 'auth_provider.dart';

/// Demo customer profile shared by Profile, OTP and registration screens.
/// Starts with fictional data; edits are kept on this device only.
class ProfileProvider extends ChangeNotifier {
  static const _prefsKey = 'nexstylo_profile_v1';

  ProfileProvider({this.remote = false, ApiClient? api}) : _api = api {
    if (remote) _profile = const UserProfile(name: '', mobile: '', email: '');
  }

  /// Remote mode: the profile is the signed-in customer's backend account.
  final bool remote;
  final ApiClient? _api;

  UserProfile _profile = kDemoUser;

  /// Backend account fields the app has no widget for yet.
  String username = '';
  String gender = '';
  DateTime? dateOfBirth;

  /// Profile photo URL (backend `profile` S3 key), empty when none.
  String photoUrl = '';

  /// Signed out: forget the account.
  void resetAccount() {
    _profile = remote
        ? const UserProfile(name: '', mobile: '', email: '')
        : kDemoUser;
    username = '';
    gender = '';
    dateOfBirth = null;
    photoUrl = '';
    notifyListeners();
  }

  /// Saves a new display name through `PUT update-user` (the backend keeps
  /// first and last name separately; email and mobile can only change with
  /// OTPs via `update-user-contact`). Returns an error message or null.
  Future<String?> updateName(String name) async {
    final error = AuthProvider.validateName(name);
    if (error != null) return error;
    final parts = name.trim().split(RegExp(r'\s+'));
    final first = parts.first;
    final last = parts.length > 1 ? parts.sublist(1).join(' ') : '.';
    try {
      await (_api ?? ApiClient.instance).put(
        'update-user',
        body: {'firstname': first, 'lastname': last},
      );
    } on ApiException catch (e) {
      return e.message;
    }
    return loadFromServer();
  }

  ApiClient get _client => _api ?? ApiClient.instance;

  /// `PUT update-user {password, currentPassword}` (password ≥ 6 chars).
  Future<String?> changePassword(String current, String next) async {
    if (current.isEmpty) return 'Enter your current password';
    if (next.length < 6) return 'New password must be at least 6 characters';
    if (next == current) return 'New password must differ from the current one';
    try {
      await _client.put(
        'update-user',
        body: {'password': next, 'currentPassword': current},
      );
    } on ApiException catch (e) {
      return e.message;
    }
    return null;
  }

  /// `PUT update-user` multipart with the `profile` image at [path].
  Future<String?> uploadPhoto(String path) async {
    try {
      await _client.multipart(
        'update-user',
        method: 'PUT',
        files: {'profile': path},
      );
    } on ApiException catch (e) {
      return e.message;
    }
    return loadFromServer();
  }

  /// Sends the OTP for a NEW email / mobile (`POST send-otp`; refused when the
  /// address is already registered). [type] is `email` or `mobile`.
  Future<String?> sendContactOtp(String type, String value) async {
    final error = type == 'email'
        ? AuthProvider.validateEmail(value)
        : AuthProvider.validateMobile(value);
    if (error != null) return error;
    try {
      await _client.post(
        'send-otp',
        body: {
          'type': type,
          'name': _profile.name.isEmpty ? 'Customer' : _profile.name,
          'value': type == 'email'
              ? value.trim()
              : value
                    .replaceAll(RegExp(r'\D'), '')
                    .replaceFirst(RegExp(r'^91(?=\d{10}$)'), ''),
        },
      );
    } on ApiException catch (e) {
      return e.message;
    }
    return null;
  }

  /// `POST update-user-contact` with the OTP received for the new value.
  Future<String?> changeContact(String type, String value, String otp) async {
    if (otp.trim().length != 6) return 'Enter the 6-digit code';
    final v = type == 'email'
        ? value.trim()
        : value
              .replaceAll(RegExp(r'\D'), '')
              .replaceFirst(RegExp(r'^91(?=\d{10}$)'), '');
    try {
      await _client.post(
        'update-user-contact',
        body: type == 'email'
            ? {'email': v, 'emailOtp': otp.trim()}
            : {'mobile': v, 'mobileOtp': otp.trim()},
      );
    } on ApiException catch (e) {
      return e.message;
    }
    return loadFromServer();
  }

  /// `DELETE delete-user` — removes the account. The caller signs out.
  Future<String?> deleteAccount() async {
    try {
      await _client.delete('delete-user');
    } on ApiException catch (e) {
      return e.message;
    }
    return null;
  }

  UserProfile get profile => _profile;

  /// Validates and saves profile edits. Returns an error message or null.
  String? update({
    required String name,
    required String mobile,
    required String email,
  }) {
    final error =
        AuthProvider.validateName(name) ??
        AuthProvider.validateMobile(mobile) ??
        AuthProvider.validateEmail(email);
    if (error != null) return error;
    _profile = _profile.copyWith(
      name: name.trim(),
      mobile: mobile.replaceAll(RegExp(r'\D'), ''),
      email: email.trim(),
    );
    _persist();
    notifyListeners();
    return null;
  }

  /// Fills the profile from `GET get-user-details` (the signed-in customer).
  /// Returns an error message, or null on success.
  Future<String?> loadFromServer([ApiClient? api]) async {
    try {
      final res = await (api ?? _api ?? ApiClient.instance).get(
        'get-user-details',
      );
      applyServerUser(res.map);
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  /// Applies a backend user document (firstname, lastname, email, mobile).
  void applyServerUser(Map<String, dynamic> j) {
    String s(String k) => (j[k] ?? '').toString().trim();
    final name = '${s('firstname')} ${s('lastname')}'.trim();
    if (name.isEmpty && s('mobile').isEmpty) return;
    _profile = _profile.copyWith(
      name: name.isEmpty ? _profile.name : name,
      mobile: s('mobile').isEmpty ? _profile.mobile : s('mobile'),
      email: s('email').isEmpty ? _profile.email : s('email'),
    );
    username = s('username');
    gender = s('gender');
    dateOfBirth = DateTime.tryParse(s('dateofbirth'));
    photoUrl = s('profile').isEmpty ? '' : buildImageUrl(s('profile'));
    _persist();
    notifyListeners();
  }

  void setMobile(String mobile) {
    if (mobile == _profile.mobile) return;
    _profile = _profile.copyWith(mobile: mobile);
    _persist();
    notifyListeners();
  }

  Future<void> load() async {
    if (remote) return; // the account comes from the server
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      _profile = UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _persist() async {
    if (remote) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(_profile.toJson()));
  }
}
