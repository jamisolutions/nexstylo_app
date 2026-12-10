import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';

/// Place details for a pincode, from the public India Post lookup.
class PincodePlace {
  final String pincode;

  /// Post-office / locality names for this pincode (first is the default).
  final List<String> localities;
  final String district;
  final String state;

  const PincodePlace({
    required this.pincode,
    required this.localities,
    required this.district,
    required this.state,
  });

  String get locality => localities.isEmpty ? '' : localities.first;
}

/// `GET <VITE_PINCODE_API_URL>/<pin>` (api.postalpincode.in). External public
/// service, separate from the Nexstylo backend, so it does not go through
/// [ApiClient] (no session cookie is sent). Used only to auto-fill address
/// forms; failures are silent and the user just types the fields.
class PincodeLookupApi {
  PincodeLookupApi._();

  static const _timeout = Duration(seconds: 6);
  static final Map<String, PincodePlace?> _cache = {};

  /// Returns null when the pincode is unknown or the lookup fails.
  static Future<PincodePlace?> lookup(
    String pincode, {
    http.Client? client,
  }) async {
    final pin = pincode.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) return null;
    if (_cache.containsKey(pin)) return _cache[pin];

    final base = AppConfig.pincodeApiUrl.replaceFirst(RegExp(r'/+$'), '');
    if (base.isEmpty) return null;
    final c = client ?? http.Client();
    try {
      final res = await c.get(Uri.parse('$base/$pin')).timeout(_timeout);
      if (res.statusCode != 200) return null;
      final place = parse(jsonDecode(res.body), pin);
      _cache[pin] = place; // cache hits and genuine "not found" answers
      return place;
    } catch (_) {
      return null; // offline / timeout: don't cache, allow retry
    } finally {
      if (client == null) c.close();
    }
  }

  /// Parses `[{Status, PostOffice:[{Name,District,State,…}]}]`.
  static PincodePlace? parse(Object? json, String pin) {
    if (json is! List || json.isEmpty || json.first is! Map) return null;
    final first = json.first as Map;
    if (first['Status'] != 'Success') return null;
    final offices = first['PostOffice'];
    if (offices is! List || offices.isEmpty) return null;
    final names = <String>[];
    String district = '';
    String state = '';
    for (final o in offices) {
      if (o is! Map) continue;
      final name = (o['Name'] ?? '').toString().trim();
      if (name.isNotEmpty && !names.contains(name)) names.add(name);
      if (district.isEmpty) district = (o['District'] ?? '').toString().trim();
      if (state.isEmpty) state = (o['State'] ?? '').toString().trim();
    }
    if (district.isEmpty && state.isEmpty) return null;
    return PincodePlace(
      pincode: pin,
      localities: names,
      district: district,
      state: state,
    );
  }
}
