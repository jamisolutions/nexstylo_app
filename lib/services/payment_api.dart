import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/cart_item_model.dart';

/// What `POST make-payment` handed back.
class PaymentStart {
  /// PhonePe web checkout URL (null for a free / fully-covered order).
  final String? redirectUrl;

  /// Order's `merchantTransactionId` when the response carries it.
  final String? transactionId;

  /// The order was fully covered (coupon / Nexcoins) and is already placed.
  final bool freeOrder;

  const PaymentStart({
    this.redirectUrl,
    this.transactionId,
    this.freeOrder = false,
  });
}

enum PaymentState { success, pending, failed }

class PaymentOutcome {
  final PaymentState state;

  /// PhonePe's code, e.g. `PAYMENT_SUCCESS`.
  final String code;
  final num coinsEarned;
  const PaymentOutcome(this.state, this.code, {this.coinsEarned = 0});
}

/// `POST make-payment` + `GET check-payment/:transactionId`.
class PaymentApi {
  PaymentApi._();

  /// The merchant transaction id is the last path segment of the
  /// `…/payment-status/<id>` page PhonePe redirects to after paying.
  static String? transactionIdFromUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    final i = uri.pathSegments.indexOf('payment-status');
    if (i == -1 || i + 1 >= uri.pathSegments.length) return null;
    final id = uri.pathSegments[i + 1];
    return id.isEmpty ? null : id;
  }

  /// Body items use the product's **Mongo id** (not the SKU).
  static List<Map<String, dynamic>> itemsBody(List<CartItem> items) => [
    for (final i in items)
      {'productId': i.product.dbId, 'size': i.size, 'quantity': i.quantity},
  ];

  /// Throws [ApiException] (stock, pincode, coin balance, PhonePe failure…).
  static Future<PaymentStart> start({
    required List<CartItem> items,
    required String addressId,
    String? couponCode,
    bool useCoins = false,
    List<Map<String, dynamic>> combos = const [],
    ApiClient? api,
  }) async {
    final client = api ?? ApiClient.instance;
    final res = await client.post(
      'make-payment',
      body: {
        'items': itemsBody(items),
        if (combos.isNotEmpty) 'combos': combos,
        'AddressId': addressId,
        if (couponCode != null && couponCode.isNotEmpty)
          'couponCode': couponCode,
        'useCoins': useCoins,
      },
    );
    final m = res.map;
    // Resumed in-flight checkout: { success, message, redirectUrl }.
    final direct = m['redirectUrl'];
    // Fresh PhonePe session: { data: { instrumentResponse: { redirectInfo: { url }}, merchantTransactionId }}.
    final data = m['data'] is Map ? Map<String, dynamic>.from(m['data']) : {};
    final instrument = data['instrumentResponse'];
    final info = instrument is Map ? instrument['redirectInfo'] : null;
    final url = direct is String && direct.isNotEmpty
        ? direct
        : (info is Map && info['url'] is String ? info['url'] as String : null);
    if (url == null) {
      if (m['success'] == true) return const PaymentStart(freeOrder: true);
      throw ApiException(
        '${m['message'] ?? m['error'] ?? 'Payment could not be started.'}',
      );
    }
    final txn = data['merchantTransactionId'];
    return PaymentStart(
      redirectUrl: url,
      transactionId: txn is String ? txn : transactionIdFromUrl(url),
    );
  }

  /// `GET check-payment/:id` — proxies PhonePe's status (`code`) plus
  /// `coinsEarned`.
  static Future<PaymentOutcome> status(
    String transactionId, {
    ApiClient? api,
  }) async {
    final client = api ?? ApiClient.instance;
    final m = (await client.get('check-payment/$transactionId')).map;
    final code = '${m['code'] ?? ''}';
    final earned = m['coinsEarned'] is num ? m['coinsEarned'] as num : 0;
    if (code == 'PAYMENT_SUCCESS') {
      return PaymentOutcome(PaymentState.success, code, coinsEarned: earned);
    }
    if (code == 'PAYMENT_PENDING' || code == 'INTERNAL_SERVER_ERROR') {
      return PaymentOutcome(PaymentState.pending, code);
    }
    return PaymentOutcome(PaymentState.failed, code);
  }

  /// Polls [status] while PhonePe still reports it pending.
  static Future<PaymentOutcome> settle(
    String transactionId, {
    ApiClient? api,
    int attempts = 6,
    Duration gap = const Duration(seconds: 2),
  }) async {
    var last = const PaymentOutcome(PaymentState.pending, '');
    for (var i = 0; i < attempts; i++) {
      try {
        last = await status(transactionId, api: api);
      } on ApiException {
        // Treat a transient failure like "still pending".
      }
      if (last.state != PaymentState.pending) return last;
      if (i < attempts - 1 && gap > Duration.zero) {
        await Future<void>.delayed(gap);
      }
    }
    return last;
  }
}
