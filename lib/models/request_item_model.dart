import 'order_model.dart';
import 'request_status_model.dart';

/// The replacement variant chosen for an exchanged item.
class ReplacementVariant {
  final String color;
  final String size;

  const ReplacementVariant({required this.color, required this.size});

  Map<String, dynamic> toJson() => {'color': color, 'size': size};

  factory ReplacementVariant.fromJson(Map<String, dynamic> j) =>
      ReplacementVariant(
        color: j['color'] as String,
        size: j['size'] as String,
      );
}

/// One order line included in an exchange / return request.
class RequestItem {
  /// Snapshot of the purchased line (image, name, variant, price paid).
  final OrderItem item;

  /// Units of [item] covered by this request (≤ purchased quantity).
  final int quantity;
  final ReturnReason reason;

  /// Only set for exchanges.
  final ReplacementVariant? replacement;

  const RequestItem({
    required this.item,
    required this.quantity,
    required this.reason,
    this.replacement,
  });

  String get lineKey => item.lineKey;

  /// Price actually paid for the requested units (before order-level coupon).
  int get paidP => item.priceP * quantity;

  Map<String, dynamic> toJson() => {
    'item': item.toJson(),
    'quantity': quantity,
    'reason': reason.name,
    'replacement': replacement?.toJson(),
  };

  factory RequestItem.fromJson(Map<String, dynamic> j) => RequestItem(
    item: OrderItem.fromJson(j['item'] as Map<String, dynamic>),
    quantity: j['quantity'] as int,
    reason: ReturnReasonX.fromKey(j['reason'] as String),
    replacement: j['replacement'] == null
        ? null
        : ReplacementVariant.fromJson(j['replacement'] as Map<String, dynamic>),
  );
}
