import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';

/// Return reasons the backend accepts (`backend/utils/returnReasons.js`).
/// The key is what is sent; the label is shown in the app.
const Map<String, String> kApiReturnReasons = {
  'size_fit': 'Size or fit',
  'damaged': 'Damaged or defective',
  'wrong_item': 'Wrong item received',
  'not_as_described': 'Not as described',
  'changed_mind': 'Changed my mind',
  'other': 'Other',
};

/// Max length of the free-text comment.
const int kReturnCommentMax = 500;

/// Result of `POST orderreturn-request/:orderId` (whole-order return).
class ReturnStarted {
  final String returnAwb;
  final String message;
  const ReturnStarted(this.returnAwb, this.message);
}

/// Eligibility of one order line for an exchange (`exchange-eligibility`).
class ExchangeEligibility {
  final DateTime? returnLastDate;
  final String name;
  final String image;
  final String size;
  final num price;
  final num paidPrice;

  /// Bought inside a combo offer: only another size is allowed.
  final String? combo;

  /// Sizes of the same product that are in stock.
  final Map<String, int> availableSizes;

  const ExchangeEligibility({
    required this.returnLastDate,
    required this.name,
    required this.image,
    required this.size,
    required this.price,
    required this.paidPrice,
    required this.combo,
    required this.availableSizes,
  });

  factory ExchangeEligibility.fromApi(Map<String, dynamic> m) {
    final item = m['item'] is Map
        ? Map<String, dynamic>.from(m['item'] as Map)
        : const <String, dynamic>{};
    String s(dynamic v) => v == null ? '' : '$v';
    final sizes = <String, int>{};
    for (final e
        in (m['availableSizes'] is List
            ? m['availableSizes'] as List
            : const [])) {
      if (e is Map && e['size'] != null) {
        sizes[s(e['size'])] = e['stock'] is num
            ? (e['stock'] as num).toInt()
            : 0;
      }
    }
    return ExchangeEligibility(
      returnLastDate: DateTime.tryParse(s(m['returnLastDate']))?.toLocal(),
      name: s(item['name']),
      image: s(item['mainimage']),
      size: s(item['size']),
      price: item['price'] is num ? item['price'] as num : 0,
      paidPrice: item['paidPrice'] is num
          ? item['paidPrice'] as num
          : (item['price'] is num ? item['price'] as num : 0),
      combo: s(item['combo']).isEmpty ? null : s(item['combo']),
      availableSizes: sizes,
    );
  }
}

/// Result of `POST exchange-request/:orderId`.
class ExchangeStarted {
  /// The created exchange record (raw backend document).
  final Map<String, dynamic> exchange;

  /// Set when the replacement costs more: the customer must pay the
  /// difference on PhonePe before the return pickup is booked.
  final String? paymentRedirectUrl;
  final String message;
  const ExchangeStarted(this.exchange, this.paymentRedirectUrl, this.message);

  bool get needsPayment =>
      paymentRedirectUrl != null && paymentRedirectUrl!.isNotEmpty;
}

/// Returns (whole order) and exchanges (one line item) — customer routes of
/// `order.routes.js` and `exchange.routes.js`.
class ReturnsApi {
  ReturnsApi._();

  /// `POST orderreturn-request/:orderId {reason, comment}`. The backend
  /// returns the whole order (kept items are skipped server-side); it needs a
  /// delivered order inside the 7-day window and refuses when an exchange is
  /// open. [reason] must be a key of [kApiReturnReasons]; `other` needs a
  /// comment.
  static Future<ReturnStarted> requestReturn(
    String orderDbId, {
    required String reason,
    String comment = '',
    ApiClient? api,
  }) async {
    final client = api ?? ApiClient.instance;
    final res = await client.post(
      'orderreturn-request/$orderDbId',
      body: {'reason': reason, 'comment': comment.trim()},
    );
    final m = res.map;
    return ReturnStarted(
      '${m['return_awb'] ?? ''}',
      '${m['message'] ?? 'Return request created successfully'}',
    );
  }

  /// `GET cancelreturn-request/:orderId` — only while the pickup is still
  /// "Return Shipment Created" / "Return Pickup Scheduled".
  static Future<void> cancelReturn(String orderDbId, {ApiClient? api}) async {
    await (api ?? ApiClient.instance).get('cancelreturn-request/$orderDbId');
  }

  /// `GET exchange-eligibility/:orderId/:lineItemId`. Throws [ApiException]
  /// with the server's reason when the line cannot be exchanged.
  static Future<ExchangeEligibility> exchangeEligibility(
    String orderDbId,
    String lineItemId, {
    ApiClient? api,
  }) async {
    final res = await (api ?? ApiClient.instance).get(
      'exchange-eligibility/$orderDbId/$lineItemId',
    );
    return ExchangeEligibility.fromApi(res.map);
  }

  /// `POST exchange-request/:orderId`. Same product, other size unless
  /// [targetProductId] is given (not allowed for combo items).
  static Future<ExchangeStarted> requestExchange(
    String orderDbId, {
    required String lineItemId,
    required String targetSize,
    String? targetProductId,
    String reason = '',
    ApiClient? api,
  }) async {
    final res = await (api ?? ApiClient.instance).post(
      'exchange-request/$orderDbId',
      body: {
        'line_item_id': lineItemId,
        'target_size': targetSize,
        'target_product_id': ?targetProductId,
        if (reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    final m = res.map;
    final url = m['redirectUrl'];
    return ExchangeStarted(
      m['exchange'] is Map
          ? Map<String, dynamic>.from(m['exchange'] as Map)
          : const {},
      url is String && url.isNotEmpty ? url : null,
      '${m['message'] ?? ''}',
    );
  }

  /// `GET cancel-exchange-request/:exchangeId`.
  static Future<String> cancelExchange(
    String exchangeId, {
    ApiClient? api,
  }) async {
    final res = await (api ?? ApiClient.instance).get(
      'cancel-exchange-request/$exchangeId',
    );
    return '${res.map['message'] ?? 'Exchange request cancelled'}';
  }

  /// `GET my-exchanges` — raw exchange documents, newest first.
  static Future<List<Map<String, dynamic>>> myExchanges({
    ApiClient? api,
  }) async {
    final res = await (api ?? ApiClient.instance).get('my-exchanges');
    return [
      for (final e in res.list)
        if (e is Map) Map<String, dynamic>.from(e),
    ];
  }
}

/// Convenience for screens: the server's message for a failed call.
String returnsErrorMessage(Object e) =>
    e is ApiException ? e.message : 'Something went wrong. Please try again.';
