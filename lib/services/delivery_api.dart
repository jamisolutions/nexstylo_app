import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';

/// Result of a pincode serviceability check.
class DeliveryEstimate {
  final String pincode;
  final bool serviceable;

  /// "District, State" (best effort; empty when the lookup failed).
  final String place;

  /// Courier's expected delivery date (`expected_delivery_date`).
  final DateTime? expectedDelivery;

  /// When the parcel is handed to the courier (`pickupDate`).
  final DateTime? pickupDate;

  /// Transit days quoted by the courier (`tat`).
  final int? tatDays;

  const DeliveryEstimate({
    required this.pincode,
    required this.serviceable,
    this.place = '',
    this.expectedDelivery,
    this.pickupDate,
    this.tatDays,
  });
}

/// `POST check-pincode` + `GET pincode/:pin` (public endpoints).
class DeliveryApi {
  DeliveryApi._();

  /// Throws [ApiException] on network / server errors. A pincode the courier
  /// does not serve is a normal result (`serviceable == false`), not an error.
  static Future<DeliveryEstimate> check(
    String pincode, {
    ApiClient? api,
  }) async {
    final client = api ?? ApiClient.instance;
    final results = await Future.wait<Object?>([
      _estimate(client, pincode),
      _place(client, pincode),
    ]);
    final estimate = results[0] as DeliveryEstimate;
    return DeliveryEstimate(
      pincode: pincode,
      serviceable: estimate.serviceable,
      place: results[1] as String,
      expectedDelivery: estimate.expectedDelivery,
      pickupDate: estimate.pickupDate,
      tatDays: estimate.tatDays,
    );
  }

  static Future<DeliveryEstimate> _estimate(
    ApiClient api,
    String pincode,
  ) async {
    try {
      final res = await api.post(
        'check-pincode',
        body: {'destination_pin': pincode},
      );
      final m = res.map;
      return DeliveryEstimate(
        pincode: pincode,
        serviceable: m['serviceable'] != false,
        expectedDelivery: _date(m['expected_delivery_date']),
        pickupDate: _date(m['pickupDate']),
        tatDays: m['tat'] is num ? (m['tat'] as num).toInt() : null,
      );
    } on ApiException catch (e) {
      final body = e.body;
      if (e.statusCode == 400 && body is Map && body['serviceable'] == false) {
        return DeliveryEstimate(pincode: pincode, serviceable: false);
      }
      rethrow;
    }
  }

  /// `GET pincode/:pin` proxies India Post: `[{Status, PostOffice:[{District,
  /// State, ...}]}]`. Cosmetic only, so any failure just yields ''.
  static Future<String> _place(ApiClient api, String pincode) async {
    try {
      final res = await api.get('pincode/$pincode');
      final body = res.body;
      final first = body is List && body.isNotEmpty ? body.first : body;
      if (first is! Map || first['Status'] != 'Success') return '';
      final offices = first['PostOffice'];
      if (offices is! List || offices.isEmpty || offices.first is! Map) {
        return '';
      }
      final o = offices.first as Map;
      return [
        o['District'],
        o['State'],
      ].whereType<String>().where((s) => s.isNotEmpty).join(', ');
    } catch (_) {
      return '';
    }
  }

  /// Accepts "2025-09-20", "2025-09-20 23:59" or full ISO timestamps.
  static DateTime? _date(dynamic v) {
    if (v is! String || v.length < 10) return null;
    final d = DateTime.tryParse(v.substring(0, 10));
    return d == null ? null : DateTime(d.year, d.month, d.day);
  }
}
