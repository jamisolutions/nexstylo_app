import 'address_model.dart';
import 'cart_item_model.dart';
import 'checkout_model.dart';
import 'api/media_dtos.dart' show ApiProductSummary;

enum OrderStatus {
  confirmed,
  packed,
  shipped,
  outForDelivery,
  delivered,
  cancelled,
}

extension OrderStatusX on OrderStatus {
  String get label {
    switch (this) {
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.packed:
        return 'Packed';
      case OrderStatus.shipped:
        return 'Shipped';
      case OrderStatus.outForDelivery:
        return 'Out for Delivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  bool get isActive =>
      this == OrderStatus.confirmed ||
      this == OrderStatus.packed ||
      this == OrderStatus.shipped ||
      this == OrderStatus.outForDelivery;

  /// The delivery address may still be changed before the order ships.
  bool get canEditAddress =>
      this == OrderStatus.confirmed || this == OrderStatus.packed;

  /// Position on the delivery journey (0 = confirmed … 4 = delivered).
  int get progressIndex {
    switch (this) {
      case OrderStatus.confirmed:
      case OrderStatus.cancelled:
        return 0;
      case OrderStatus.packed:
        return 1;
      case OrderStatus.shipped:
        return 2;
      case OrderStatus.outForDelivery:
        return 3;
      case OrderStatus.delivered:
        return 4;
    }
  }

  String get storageKey => name;

  static OrderStatus fromKey(String key) => OrderStatus.values.firstWhere(
    (s) => s.name == key,
    orElse: () => OrderStatus.confirmed,
  );
}

/// Payment state of an order (simulated — no real gateway).
enum PaymentStatus { paid, pending, failed }

extension PaymentStatusX on PaymentStatus {
  String get label => switch (this) {
    PaymentStatus.paid => 'Paid',
    PaymentStatus.pending => 'Pay on Delivery',
    PaymentStatus.failed => 'Payment Failed',
  };

  static PaymentStatus fromKey(String? key, String paymentLabel) {
    for (final s in PaymentStatus.values) {
      if (s.name == key) return s;
    }
    return paymentLabel == 'COD' ? PaymentStatus.pending : PaymentStatus.paid;
  }
}

/// A snapshot of a purchased product (decoupled from the live catalogue).
class OrderItem {
  final String productId;
  final String name;
  final String subtitle;
  final String image;
  final String color;
  final String size;
  final int quantity;
  final int priceP;
  final int mrpP;

  /// Backend: the product's Mongo `_id` and the ids of each purchased unit
  /// (`line_item_id`; the backend stores one entry per unit).
  final String dbProductId;
  final List<String> lineItemIds;

  const OrderItem({
    required this.productId,
    required this.name,
    required this.subtitle,
    required this.image,
    required this.color,
    required this.size,
    required this.quantity,
    required this.priceP,
    required this.mrpP,
    this.dbProductId = '',
    this.lineItemIds = const [],
  });

  int get discountPercent {
    if (mrpP <= 0 || priceP >= mrpP) return 0;
    return ((mrpP - priceP) * 100 / mrpP).round();
  }

  /// Stable identity of this line within its order (product + variant).
  String get lineKey => '$productId|$color|$size';

  int get lineTotalP => priceP * quantity;

  factory OrderItem.fromCartItem(CartItem c) => OrderItem(
    productId: c.product.id,
    name: c.product.name,
    subtitle: c.product.subtitle,
    image: c.product.images.first,
    color: c.color,
    size: c.size,
    quantity: c.quantity,
    priceP: c.unitPriceP,
    mrpP: c.unitMrpP,
  );

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'subtitle': subtitle,
    'image': image,
    'color': color,
    'size': size,
    'quantity': quantity,
    'priceP': priceP,
    'mrpP': mrpP,
  };

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
    productId: j['productId'] as String,
    name: j['name'] as String,
    subtitle: j['subtitle'] as String? ?? '',
    image: j['image'] as String,
    color: j['color'] as String,
    size: j['size'] as String,
    quantity: j['quantity'] as int,
    priceP: j['priceP'] as int,
    mrpP: j['mrpP'] as int,
  );
}

/// A placed order. Stored locally in order history.
class Order {
  final String id;
  final DateTime placedAt;
  final OrderStatus status;
  final List<OrderItem> items;
  final Address address;
  final String paymentLabel;
  final PriceBreakdown price;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;
  final String? refundStatus;

  /// Defaults: COD → pending, everything else → paid.
  final PaymentStatus paymentStatus;

  /// Last failed payment attempt (Payment Failed screen).
  final DateTime? paymentAttemptAt;
  final String? paymentFailureReason;

  /// Coupon applied at checkout; marked used only once payment succeeds.
  final String? couponCode;

  /// Reason picked on Cancel Order, plus the optional note.
  final String? cancelReason;
  final String? cancelNote;

  // ---- Backend fields (empty for demo orders) -----------------------------

  /// Mongo `_id` of the order (used by `cancel-shipment`).
  final String dbId;

  /// The backend's own status text, e.g. "In Transit".
  final String rawStatus;

  /// Courier waybill of the forward / return shipment.
  final String awb;
  final String returnAwb;
  final DateTime? packedAt;

  /// Rupees the order's coins, combos and coupon took off.
  final int coinDiscountP;
  final int comboDiscountP;

  /// Backend `merchant_transaction_id` (links an order to its PhonePe payment).
  final String merchantTxnId;

  /// Return request recorded on the order (backend `returnRequestedAt`,
  /// `returnReason` key, `returnComment`).
  final DateTime? returnRequestedAt;
  final String returnReasonKey;
  final String returnComment;

  const Order({
    required this.id,
    required this.placedAt,
    required this.status,
    required this.items,
    required this.address,
    required this.paymentLabel,
    required this.price,
    this.deliveredAt,
    this.cancelledAt,
    this.refundStatus,
    PaymentStatus? paymentStatus,
    this.paymentAttemptAt,
    this.paymentFailureReason,
    this.couponCode,
    this.cancelReason,
    this.cancelNote,
    this.dbId = '',
    this.rawStatus = '',
    this.awb = '',
    this.returnAwb = '',
    this.packedAt,
    this.coinDiscountP = 0,
    this.comboDiscountP = 0,
    this.merchantTxnId = '',
    this.returnRequestedAt,
    this.returnReasonKey = '',
    this.returnComment = '',
  }) : paymentStatus =
           paymentStatus ??
           (paymentLabel == 'COD' ? PaymentStatus.pending : PaymentStatus.paid);

  bool get isPaid => paymentStatus == PaymentStatus.paid;
  bool get paymentFailed => paymentStatus == PaymentStatus.failed;

  /// The demo "Retry Payment" flow only exists for local orders; a failed
  /// real payment is simply a new checkout.
  bool get canRetryPayment => paymentFailed && rawStatus.isEmpty;

  /// Orders can be cancelled until they are out for delivery.
  bool get canCancel =>
      (rawStatus.isEmpty || _cancellableRaw.contains(rawStatus)) &&
      (status == OrderStatus.confirmed ||
          status == OrderStatus.packed ||
          status == OrderStatus.shipped);

  /// Backend statuses `cancel-shipment` accepts (everything else is refused:
  /// unpaid, dispatched, delivered or already cancelled).
  static const _cancellableRaw = {
    'Payment Completed',
    'Packed',
    'Shipment Created',
    'In Transit',
    'Pending',
  };

  int get totalQuantity => items.fold(0, (sum, i) => sum + i.quantity);

  OrderItem? itemByKey(String key) {
    for (final i in items) {
      if (i.lineKey == key) return i;
    }
    return null;
  }

  Order copyWith({
    Address? address,
    OrderStatus? status,
    String? paymentLabel,
    PaymentStatus? paymentStatus,
    DateTime? paymentAttemptAt,
    String? paymentFailureReason,
    DateTime? cancelledAt,
    String? refundStatus,
    String? cancelReason,
    String? cancelNote,
  }) => Order(
    id: id,
    placedAt: placedAt,
    status: status ?? this.status,
    items: items,
    address: address ?? this.address,
    paymentLabel: paymentLabel ?? this.paymentLabel,
    price: price,
    deliveredAt: deliveredAt,
    cancelledAt: cancelledAt ?? this.cancelledAt,
    refundStatus: refundStatus ?? this.refundStatus,
    paymentStatus: paymentStatus ?? this.paymentStatus,
    paymentAttemptAt: paymentAttemptAt ?? this.paymentAttemptAt,
    paymentFailureReason: paymentFailureReason ?? this.paymentFailureReason,
    couponCode: couponCode,
    cancelReason: cancelReason ?? this.cancelReason,
    cancelNote: cancelNote ?? this.cancelNote,
    dbId: dbId,
    rawStatus: rawStatus,
    awb: awb,
    returnAwb: returnAwb,
    packedAt: packedAt,
    coinDiscountP: coinDiscountP,
    comboDiscountP: comboDiscountP,
    merchantTxnId: merchantTxnId,
    returnRequestedAt: returnRequestedAt,
    returnReasonKey: returnReasonKey,
    returnComment: returnComment,
  );

  /// Whether this order has a courier shipment that can be tracked.
  bool get hasShipment =>
      awb.isNotEmpty && awb != 'Delivery service not started';

  Map<String, dynamic> toJson() => {
    'id': id,
    'placedAt': placedAt.toIso8601String(),
    'status': status.name,
    'items': items.map((i) => i.toJson()).toList(),
    'address': address.toJson(),
    'paymentLabel': paymentLabel,
    'price': price.toJson(),
    'deliveredAt': deliveredAt?.toIso8601String(),
    'cancelledAt': cancelledAt?.toIso8601String(),
    'refundStatus': refundStatus,
    'paymentStatus': paymentStatus.name,
    'paymentAttemptAt': paymentAttemptAt?.toIso8601String(),
    'paymentFailureReason': paymentFailureReason,
    'couponCode': couponCode,
    'cancelReason': cancelReason,
    'cancelNote': cancelNote,
  };

  /// Maps a backend order (`get-user-orders` row) onto the app model.
  ///
  /// The backend stores one `product_details` entry per purchased unit (the
  /// full product document + `size`, `line_item_id`); units of the same
  /// product and size are grouped into one line with a quantity.
  factory Order.fromApi(Map<String, dynamic> j) {
    String s(dynamic v) => v == null ? '' : '$v'.trim();
    int paise(dynamic v) => v is num ? (v * 100).round() : 0;
    DateTime? date(dynamic v) => DateTime.tryParse(s(v))?.toLocal();

    final grouped = <String, OrderItem>{};
    var mrpTotal = 0;
    var priceTotal = 0;
    var units = 0;
    for (final e
        in (j['product_details'] is List
            ? j['product_details'] as List
            : const [])) {
      if (e is! Map) continue;
      final m = Map<String, dynamic>.from(e);
      final sale = m['sale_price'] is num
          ? m['sale_price'] as num
          : (m['regular_price'] is num ? m['regular_price'] as num : 0);
      final regular = m['regular_price'] is num
          ? m['regular_price'] as num
          : sale;
      final summary = ApiProductSummary.fromJson(m);
      final key = '${s(m['_id'])}|${s(m['size'])}';
      final lineId = s(m['line_item_id']);
      final prev = grouped[key];
      units++;
      mrpTotal += paise(regular);
      priceTotal += paise(sale);
      grouped[key] = prev == null
          ? OrderItem(
              productId: summary.productId,
              dbProductId: s(m['_id']),
              name: summary.name,
              subtitle: '',
              image: summary.mainimage,
              color: '',
              size: s(m['size']),
              quantity: 1,
              priceP: paise(sale),
              mrpP: paise(regular),
              lineItemIds: [if (lineId.isNotEmpty) lineId],
            )
          : OrderItem(
              productId: prev.productId,
              dbProductId: prev.dbProductId,
              name: prev.name,
              subtitle: '',
              image: prev.image,
              color: '',
              size: prev.size,
              quantity: prev.quantity + 1,
              priceP: prev.priceP,
              mrpP: prev.mrpP,
              lineItemIds: [...prev.lineItemIds, if (lineId.isNotEmpty) lineId],
            );
    }

    final payment =
        j['paymentDetails'] is List &&
            (j['paymentDetails'] as List).isNotEmpty &&
            (j['paymentDetails'] as List).first is Map
        ? Map<String, dynamic>.from((j['paymentDetails'] as List).first as Map)
        : const <String, dynamic>{};
    final raw = s(j['status']);
    final payStatus = s(payment['paymentStatus']);
    const failed = {
      'Payment Failed',
      'Payment Initiation Failed',
      'Payment Cancelled',
    };
    final paymentStatus =
        failed.contains(raw) ||
            payStatus == 'Payment Failed' ||
            payStatus == 'Payment Cancelled'
        ? PaymentStatus.failed
        : (payStatus == 'Initiated' ||
                  raw == 'Pending Payment' ||
                  raw == 'Processing Payment'
              ? PaymentStatus.pending
              : PaymentStatus.paid);

    final total = paise(j['totalAmount']);
    final combo = paise(j['comboDiscount']);
    final coins = paise(j['coinDiscount']);
    final couponDiscount = (priceTotal - combo - coins - total).clamp(
      0,
      priceTotal,
    );
    final status = _statusFromApi(raw);
    final updated = date(j['updatedAt']);
    final placed = date(j['createdAt']) ?? DateTime.now();
    final refund = s(payment['refundStatus']);

    return Order(
      id: s(j['delivery_id']).isEmpty ? s(j['_id']) : s(j['delivery_id']),
      dbId: s(j['_id']),
      rawStatus: raw,
      placedAt: placed,
      status: status,
      items: grouped.values.toList(),
      address: j['address'] is Map
          ? Address.fromApi(Map<String, dynamic>.from(j['address'] as Map))
          : const Address(
              id: '',
              type: 'Home',
              name: '',
              line1: '',
              city: '',
              state: '',
              pincode: '',
              phone: '',
            ),
      paymentLabel: 'PhonePe',
      price: PriceBreakdown(
        itemCount: units,
        totalMrpP: mrpTotal,
        subtotalP: priceTotal,
        productDiscountP: (mrpTotal - priceTotal).clamp(0, mrpTotal),
        couponDiscountP: couponDiscount + combo + coins,
        shippingP: 0,
        totalPayableP: total,
      ),
      deliveredAt:
          date(j['deliveredAt']) ??
          (status == OrderStatus.delivered ? (updated ?? placed) : null),
      packedAt: date(j['packedAt']),
      cancelledAt: status == OrderStatus.cancelled ? (updated ?? placed) : null,
      refundStatus: status == OrderStatus.cancelled && refund.isNotEmpty
          ? refund
          : null,
      paymentStatus: paymentStatus,
      couponCode: s(j['couponCode']).isEmpty ? null : s(j['couponCode']),
      awb: s(j['awb_no']),
      returnAwb: s(j['return_awb_no']),
      coinDiscountP: coins,
      comboDiscountP: combo,
      merchantTxnId: s(j['merchant_transaction_id']),
      returnRequestedAt: date(j['returnRequestedAt']),
      returnReasonKey: s(j['returnReason']),
      returnComment: s(j['returnComment']),
    );
  }

  /// Backend status text -> the app's delivery journey.
  static OrderStatus _statusFromApi(String raw) {
    switch (raw) {
      case 'Packed':
        return OrderStatus.packed;
      case 'In Transit':
      case 'Pending':
      case 'RTO In Transit':
        return OrderStatus.shipped;
      case 'Dispatched':
        return OrderStatus.outForDelivery;
      case 'Delivered':
      case 'Return Shipment Created':
      case 'Return Pickup Scheduled':
      case 'Out for pickup':
      case 'Return In Transit':
      case 'Return Completed':
      case 'Return Shipment Cancelled':
        return OrderStatus.delivered;
      case 'Shipment Cancelled':
      case 'Payment Failed':
      case 'Payment Initiation Failed':
      case 'Payment Cancelled':
      case 'RTO Delivered':
        return OrderStatus.cancelled;
      default: // Pending Payment, Processing Payment, Payment Completed, Shipment Created
        return OrderStatus.confirmed;
    }
  }

  factory Order.fromJson(Map<String, dynamic> j) {
    return Order(
      id: j['id'] as String,
      placedAt: DateTime.parse(j['placedAt'] as String),
      status: OrderStatusX.fromKey(j['status'] as String),
      items: (j['items'] as List)
          .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      address: Address.fromJson(j['address'] as Map<String, dynamic>),
      paymentLabel: j['paymentLabel'] as String,
      price: PriceBreakdown.fromJson(j['price'] as Map<String, dynamic>),
      deliveredAt: j['deliveredAt'] == null
          ? null
          : DateTime.parse(j['deliveredAt'] as String),
      cancelledAt: j['cancelledAt'] == null
          ? null
          : DateTime.parse(j['cancelledAt'] as String),
      refundStatus: j['refundStatus'] as String?,
      paymentStatus: PaymentStatusX.fromKey(
        j['paymentStatus'] as String?,
        j['paymentLabel'] as String,
      ),
      paymentAttemptAt: j['paymentAttemptAt'] == null
          ? null
          : DateTime.parse(j['paymentAttemptAt'] as String),
      paymentFailureReason: j['paymentFailureReason'] as String?,
      couponCode: j['couponCode'] as String?,
      cancelReason: j['cancelReason'] as String?,
      cancelNote: j['cancelNote'] as String?,
    );
  }
}
