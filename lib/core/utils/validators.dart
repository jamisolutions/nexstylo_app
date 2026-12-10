/// Lightweight form validators used by address / pincode / delivery inputs.
class Validators {
  Validators._();

  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) return 'Name is required';
    if (value.trim().length < 3) return 'Enter a valid name';
    return null;
  }

  /// Indian 10 digit mobile number (optionally prefixed with +91 / 0).
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    final digits = value.replaceAll(RegExp(r'\D'), '');
    final local = digits.length > 10
        ? digits.substring(digits.length - 10)
        : digits;
    if (local.length != 10 || !RegExp(r'^[6-9]\d{9}$').hasMatch(local)) {
      return 'Enter a valid 10 digit mobile number';
    }
    return null;
  }

  /// 6 digit Indian pincode, cannot start with 0.
  static bool isPincode(String? value) {
    if (value == null) return false;
    return RegExp(r'^[1-9][0-9]{5}$').hasMatch(value.trim());
  }

  static String? pincode(String? value) {
    if (value == null || value.trim().isEmpty) return 'Pincode is required';
    if (!isPincode(value)) return 'Enter a valid 6 digit pincode';
    return null;
  }
}
