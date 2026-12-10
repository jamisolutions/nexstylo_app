import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';

/// Why an OTP was requested.
enum OtpPurpose { login, register }

/// Everything the backend's `POST /add-user` needs. The backend is the source
/// of truth, so the sign-up form collects exactly these fields.
class RegistrationData {
  final String firstName;
  final String lastName;
  final String username;
  final String gender;

  /// ISO date, `yyyy-MM-dd`.
  final String dateOfBirth;
  final String email;
  final String mobile;
  final String address;
  final String pincode;
  final String village;
  final String district;
  final String state;
  final String country;
  final String password;

  const RegistrationData({
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.gender,
    required this.dateOfBirth,
    required this.email,
    required this.mobile,
    required this.address,
    required this.pincode,
    required this.village,
    required this.district,
    required this.state,
    required this.country,
    required this.password,
  });

  String get fullName => '$firstName $lastName'.trim();
}

/// One password requirement and whether it is met.
class PasswordCheck {
  final String label;
  final bool met;
  const PasswordCheck(this.label, this.met);
}

/// Password rules shown on Register / Reset Password (stricter than the
/// backend's 6-character minimum, which login still accepts).
class PasswordRules {
  PasswordRules._();

  static List<PasswordCheck> check(String pw) => [
    PasswordCheck('At least 8 characters', pw.length >= 8),
    PasswordCheck('Include a number', RegExp(r'\d').hasMatch(pw)),
    PasswordCheck('Include a capital letter', RegExp(r'[A-Z]').hasMatch(pw)),
    PasswordCheck(
      'Include a special character',
      RegExp(r'[^A-Za-z0-9\s]').hasMatch(pw),
    ),
  ];

  static bool isValid(String pw) => check(pw).every((c) => c.met);
}

/// Real authentication against the NEXSTYLO backend.
///
/// The backend session is an httpOnly `token` cookie handled by [ApiClient];
/// this provider only tracks whether a valid session exists and runs the
/// login / register / reset flows:
///
/// * password login   `POST user-login {email, password}` (email OR mobile)
/// * OTP login        `POST send-otp-1 {type, value}` then
///                    `POST user-otp-login {type, value, otp}`
/// * registration     `POST send-otp` for email AND mobile, then
///                    `POST add-user` (multipart) with both OTPs
/// * password reset   `POST send-otp-1` then `POST reset-password`
class AuthProvider extends ChangeNotifier {
  /// [signedIn] only seeds the state for tests that exercise signed-in
  /// screens without going through the login flow.
  AuthProvider({ApiClient? api, @visibleForTesting bool signedIn = false})
    : _api = api ?? ApiClient.instance,
      _signedIn = signedIn {
    _api.onSessionExpired = _onSessionExpired;
  }

  final ApiClient _api;

  static const int resendSeconds = 30;

  bool _signedIn;
  bool _busy = false;

  /// From `GET check-login`.
  String _username = '';
  String? _profileKey;

  // ---- OTP session (memory only) -------------------------------------------
  OtpPurpose? _otpPurpose;
  String? _otpMobile; // login: the mobile; register: the mobile being verified
  RegistrationData? _pendingRegistration;

  // ---- Password reset session (memory only) --------------------------------
  String? _resetMobile;
  bool _resetCompleted = false;

  bool get isSignedIn => _signedIn;
  bool get isBusy => _busy;
  String get username => _username;

  /// S3 key of the profile photo, if any.
  String? get profileKey => _profileKey;

  OtpPurpose? get otpPurpose => _otpPurpose;
  String? get otpMobile => _otpMobile;
  String? get otpEmail => _pendingRegistration?.email;
  bool get hasOtpSession => _otpPurpose != null;

  /// Registration needs an email code *and* a mobile code.
  bool get needsEmailOtp => _otpPurpose == OtpPurpose.register;

  String? get resetMobile => _resetMobile;
  bool get hasResetSession => _resetMobile != null;
  bool get resetCompleted => _resetCompleted;

  // ---- Validation ------------------------------------------------------------

  /// 10 digits starting 6–9 (the backend itself only requires 10 digits).
  static String? validateMobile(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Enter your mobile number';
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
      return 'Enter a valid 10-digit mobile number';
    }
    return null;
  }

  static String? validateName(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter your full name';
    if (v.length < 3) return 'Name must be at least 3 characters';
    return null;
  }

  static String? validateRequired(String? value, String label) =>
      (value ?? '').trim().isEmpty ? 'Enter $label' : null;

  /// Backend rule (`GET check-username`): 5+ chars, lowercase letters,
  /// digits and `_` only.
  static String? validateUsername(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Choose a username';
    if (v.length < 5) return 'Username must be at least 5 characters';
    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(v)) {
      return 'Use lowercase letters, numbers and _ only';
    }
    return null;
  }

  static String? validatePincode(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter your pincode';
    if (!RegExp(r'^\d{6}$').hasMatch(v)) return 'Enter a valid 6-digit pincode';
    return null;
  }

  static String? validateOptionalEmail(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return null;
    return validateEmail(v);
  }

  static String? validateEmail(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter your email address';
    if (!RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$').hasMatch(v)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String digits(String v) => v.replaceAll(RegExp(r'\D'), '');

  // ---- Plumbing ------------------------------------------------------------

  /// Runs [body], mapping [ApiException] to its message. Returns the error
  /// message, or null on success.
  Future<String?> _guarded(Future<void> Function() body) async {
    if (_busy) return 'Please wait…';
    _busy = true;
    notifyListeners();
    try {
      await body();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Something went wrong. Please try again.';
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  void _onSessionExpired() {
    if (!_signedIn) return;
    _signedIn = false;
    _username = '';
    _profileKey = null;
    notifyListeners();
  }

  /// Confirms the cookie session with `GET check-login` and records the user.
  Future<void> _confirmSession() async {
    final res = await _api.get('check-login');
    _username = (res.map['username'] as String?) ?? '';
    final profile = res.map['profile'];
    _profileKey = profile is String && profile.isNotEmpty ? profile : null;
    _signedIn = true;
  }

  // ---- Startup ---------------------------------------------------------------

  /// Restores the saved session. A stored token is trusted when the server
  /// cannot be reached; it is dropped when the server rejects it.
  Future<void> load() async {
    await _api.init();
    if (!_api.hasSession) return;
    try {
      await _confirmSession();
    } on ApiException catch (e) {
      // Offline: keep the session; 401/403 already cleared it in ApiClient.
      _signedIn = e.isNetwork || (e.statusCode ?? 0) >= 500;
    }
    notifyListeners();
  }

  // ---- Password login --------------------------------------------------------

  /// [identifier] is an email address or a 10-digit mobile number.
  Future<String?> loginWithPassword(String identifier, String password) {
    final id = identifier.trim();
    if (id.isEmpty) return Future.value('Enter your email or mobile number');
    if (password.isEmpty) return Future.value('Enter your password');
    return _guarded(() async {
      await _api.post('user-login', body: {'email': id, 'password': password});
      await _confirmSession();
    });
  }

  // ---- OTP login -------------------------------------------------------------

  /// Sends a login code to a registered mobile (via WhatsApp).
  Future<String?> requestLoginOtp(String mobile) {
    final error = validateMobile(mobile);
    if (error != null) return Future.value(error);
    final number = digits(mobile);
    return _guarded(() async {
      await _api.post('send-otp-1', body: {'type': 'mobile', 'value': number});
      _otpPurpose = OtpPurpose.login;
      _otpMobile = number;
      _pendingRegistration = null;
    });
  }

  /// Verifies the login code and signs in.
  Future<String?> verifyLoginOtp(String code) {
    final mobile = _otpMobile;
    if (_otpPurpose != OtpPurpose.login || mobile == null) {
      return Future.value('Session expired. Please start again.');
    }
    final otp = digits(code);
    if (otp.length != 6) return Future.value('Enter the 6-digit OTP');
    return _guarded(() async {
      await _api.post(
        'user-otp-login',
        body: {'type': 'mobile', 'value': mobile, 'otp': otp},
      );
      await _confirmSession();
      _clearOtp();
    });
  }

  // ---- Registration ----------------------------------------------------------

  /// Sends the email and mobile codes the backend requires for sign-up.
  Future<String?> startRegistration(RegistrationData data) {
    return _guarded(() async {
      await _sendRegistrationOtps(data);
      _otpPurpose = OtpPurpose.register;
      _otpMobile = data.mobile;
      _pendingRegistration = data;
    });
  }

  Future<void> _sendRegistrationOtps(RegistrationData d) async {
    await _api.post(
      'send-otp',
      body: {'type': 'email', 'name': d.fullName, 'value': d.email},
    );
    await _api.post(
      'send-otp',
      body: {'type': 'mobile', 'name': d.fullName, 'value': d.mobile},
    );
  }

  /// Creates the account (`add-user`) with both codes, then signs in.
  Future<String?> completeRegistration({
    required String emailOtp,
    required String mobileOtp,
  }) {
    final d = _pendingRegistration;
    if (_otpPurpose != OtpPurpose.register || d == null) {
      return Future.value('Session expired. Please start again.');
    }
    if (digits(emailOtp).length != 6) {
      return Future.value('Enter the 6-digit email OTP');
    }
    if (digits(mobileOtp).length != 6) {
      return Future.value('Enter the 6-digit mobile OTP');
    }
    return _guarded(() async {
      await _api.multipart(
        'add-user',
        fields: {
          'firstname': d.firstName,
          'lastname': d.lastName,
          'username': d.username,
          'gender': d.gender,
          'dateofbirth': d.dateOfBirth,
          'email': d.email,
          'mobile': d.mobile,
          'address': d.address,
          'pincode': d.pincode,
          'village': d.village,
          'district': d.district,
          'state': d.state,
          'country': d.country,
          'password': d.password,
          'emailotp': digits(emailOtp),
          'mobileotp': digits(mobileOtp),
        },
      );
      // add-user does not start a session — sign in with the new credentials.
      await _api.post(
        'user-login',
        body: {'email': d.email, 'password': d.password},
      );
      await _confirmSession();
      _clearOtp();
    });
  }

  // ---- Resend ----------------------------------------------------------------

  Future<String?> resendOtp() {
    final purpose = _otpPurpose;
    if (purpose == null) {
      return Future.value('Session expired. Please start again.');
    }
    return _guarded(() async {
      if (purpose == OtpPurpose.login) {
        await _api.post(
          'send-otp-1',
          body: {'type': 'mobile', 'value': _otpMobile},
        );
      } else {
        await _sendRegistrationOtps(_pendingRegistration!);
      }
    });
  }

  void _clearOtp() {
    _otpPurpose = null;
    _otpMobile = null;
    _pendingRegistration = null;
  }

  void cancelOtp() {
    _clearOtp();
    notifyListeners();
  }

  // ---- Password reset --------------------------------------------------------

  /// Sends a reset code to a registered mobile.
  Future<String?> startPasswordReset(String mobile) {
    final error = validateMobile(mobile);
    if (error != null) return Future.value(error);
    final number = digits(mobile);
    return _guarded(() async {
      await _api.post('send-otp-1', body: {'type': 'mobile', 'value': number});
      _resetMobile = number;
      _resetCompleted = false;
    });
  }

  Future<String?> resendResetOtp() {
    final mobile = _resetMobile;
    if (mobile == null) {
      return Future.value('Reset session expired. Please start again.');
    }
    return _guarded(() async {
      await _api.post('send-otp-1', body: {'type': 'mobile', 'value': mobile});
    });
  }

  /// `POST reset-password {type, value, otp, password}`.
  Future<String?> completePasswordReset(
    String otp,
    String password,
    String confirm,
  ) {
    final mobile = _resetMobile;
    if (mobile == null) {
      return Future.value('Reset session expired. Please start again.');
    }
    if (digits(otp).length != 6) return Future.value('Enter the 6-digit OTP');
    if (!PasswordRules.isValid(password)) {
      return Future.value('Password does not meet all requirements');
    }
    if (password != confirm) return Future.value('Passwords do not match');
    return _guarded(() async {
      await _api.post(
        'reset-password',
        body: {
          'type': 'mobile',
          'value': mobile,
          'otp': digits(otp),
          'password': password,
        },
      );
      _resetMobile = null;
      _resetCompleted = true;
    });
  }

  void clearReset() {
    _resetMobile = null;
    _resetCompleted = false;
    notifyListeners();
  }

  // ---- Logout ----------------------------------------------------------------

  Future<void> logout() async {
    try {
      await _api.get('user-logout');
    } catch (_) {
      // Sign out locally even if the server cannot be reached.
    }
    await _api.clearSession();
    _signedIn = false;
    _username = '';
    _profileKey = null;
    _clearOtp();
    _resetMobile = null;
    _resetCompleted = false;
    notifyListeners();
  }
}
