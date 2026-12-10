import '../exchange_return_model.dart';
import '../order_model.dart';
import '../request_item_model.dart';
import '../request_status_model.dart';

/// Maps backend returns (order statuses) and exchanges (`my-exchanges`
/// documents) onto the app's [ExchangeReturnRequest] history model.

/// Value sent to `orderreturn-request` for the app's per-item reasons.
String apiReasonKey(ReturnReason r) {
  switch (r) {
    case ReturnReason.sizeTooSmall:
    case ReturnReason.sizeTooLarge:
    case ReturnReason.poorFit:
      return 'size_fit';
    case ReturnReason.wrongItem:
      return 'wrong_item';
    case ReturnReason.qualityIssue:
    case ReturnReason.damaged:
      return 'damaged';
    case ReturnReason.differsFromImage:
      return 'not_as_described';
    case ReturnReason.changedMind:
      return 'changed_mind';
    case ReturnReason.other:
      return 'other';
  }
}

ReturnReason reasonFromApiKey(String key) {
  switch (key) {
    case 'size_fit':
      return ReturnReason.poorFit;
    case 'wrong_item':
      return ReturnReason.wrongItem;
    case 'damaged':
      return ReturnReason.damaged;
    case 'not_as_described':
      return ReturnReason.differsFromImage;
    case 'changed_mind':
      return ReturnReason.changedMind;
    default:
      return ReturnReason.other;
  }
}

/// Order statuses that mean a return exists for the order.
const Set<String> kReturnOrderStatuses = {
  'Return Shipment Created',
  'Return Pickup Scheduled',
  'Out for pickup',
  'Return In Transit',
  'Return Completed',
  'Return Shipment Cancelled',
};

/// Return statuses the customer can still cancel (`cancelreturn-request`).
const Set<String> kReturnCancellableStatuses = {
  'Return Shipment Created',
  'Return Pickup Scheduled',
};

RequestStatus returnStatusFromRaw(String raw) {
  switch (raw) {
    case 'Return Pickup Scheduled':
    case 'Out for pickup':
      return RequestStatus.pickupScheduled;
    case 'Return In Transit':
      return RequestStatus.pickedUp;
    case 'Return Completed':
      return RequestStatus.refunded;
    case 'Return Shipment Cancelled':
      return RequestStatus.cancelled;
    default: // Return Shipment Created
      return RequestStatus.submitted;
  }
}

RequestStatus exchangeStatusFromRaw(String raw) {
  switch (raw) {
    case 'Payment Completed':
    case 'Return Shipment Created':
    case 'Return Pickup Scheduled':
    case 'Out for pickup':
      return RequestStatus.pickupScheduled;
    case 'Return In Transit':
      return RequestStatus.pickedUp;
    case 'Return Received':
    case 'QC Failed':
    case 'Replacement Shipment Created':
    case 'Replacement In Transit':
      return RequestStatus.underReview;
    case 'Completed':
      return RequestStatus.exchangeCompleted;
    case 'Refunded':
      return RequestStatus.refunded;
    case 'Cancelled':
      return RequestStatus.cancelled;
    default: // Requested, Awaiting Payment
      return RequestStatus.submitted;
  }
}

/// The return recorded on [order], or null when it has none.
ExchangeReturnRequest? returnRequestFromOrder(Order order) {
  if (!kReturnOrderStatuses.contains(order.rawStatus)) return null;
  final status = returnStatusFromRaw(order.rawStatus);
  final at = order.returnRequestedAt ?? order.deliveredAt ?? order.placedAt;
  final reason = reasonFromApiKey(order.returnReasonKey);
  return ExchangeReturnRequest(
    id: 'RET-${order.id}',
    orderId: order.id,
    type: RequestType.returnItem,
    items: [
      for (final i in order.items)
        RequestItem(item: i, quantity: i.quantity, reason: reason),
    ],
    details: order.returnComment,
    photos: const [],
    pickupAddress: order.address,
    createdAt: at,
    status: status,
    statusTimes: {RequestStatus.submitted: at, status: at},
    refundableP: order.price.totalPayableP,
    paymentLabel: order.paymentLabel,
    pickup: order.returnAwb.isEmpty
        ? null
        : PickupInfo(
            scheduledFor: at,
            partner: 'Delhivery',
            trackingId: order.returnAwb,
          ),
    refund: status == RequestStatus.refunded
        ? RefundInfo(
            amountP: order.price.totalPayableP,
            method: 'Original Payment Method (${order.paymentLabel})',
            refundedAt: at,
          )
        : null,
  );
}

/// One `my-exchanges` document. [orders] resolves the order and the image.
ExchangeReturnRequest? exchangeRequestFromApi(
  Map<String, dynamic> j,
  List<Order> orders,
) {
  String s(dynamic v) => v == null ? '' : '$v'.trim();
  Map<String, dynamic> m(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : const {};
  int paise(dynamic v) => v is num ? (v * 100).round() : 0;

  final dbOrderId = s(j['order_id']);
  final order = orders.where((o) => o.dbId == dbOrderId).firstOrNull;
  if (order == null) return null;
  final original = m(j['original']);
  final requested = m(j['requested']);
  final lineId = s(j['line_item_id']);
  final base =
      order.items.where((i) => i.lineItemIds.contains(lineId)).firstOrNull ??
      order.items.first;
  final status = exchangeStatusFromRaw(s(j['status']));
  final created =
      DateTime.tryParse(s(j['createdAt']))?.toLocal() ?? order.placedAt;
  final updated = DateTime.tryParse(s(j['updatedAt']))?.toLocal() ?? created;
  final item = OrderItem(
    productId: base.productId,
    dbProductId: base.dbProductId,
    name: s(original['name']).isEmpty ? base.name : s(original['name']),
    subtitle: '',
    image: base.image,
    color: '',
    size: s(original['size']),
    quantity: 1,
    priceP: paise(original['paidPrice'] ?? original['price']),
    mrpP: paise(original['price']),
    lineItemIds: [lineId],
  );
  return ExchangeReturnRequest(
    id: s(j['_id']),
    orderId: order.id,
    type: RequestType.exchange,
    items: [
      RequestItem(
        item: item,
        quantity: 1,
        reason: ReturnReason.other,
        replacement: ReplacementVariant(color: '', size: s(requested['size'])),
      ),
    ],
    details: s(j['reason']),
    photos: const [],
    pickupAddress: order.address,
    createdAt: created,
    status: status,
    statusTimes: {RequestStatus.submitted: created, status: updated},
    refundableP: 0,
    paymentLabel: order.paymentLabel,
    pickup: s(j['return_awb_no']).isEmpty
        ? null
        : PickupInfo(
            scheduledFor: created,
            partner: 'Delhivery',
            trackingId: s(j['return_awb_no']),
          ),
    completion: status == RequestStatus.exchangeCompleted
        ? CompletionInfo(
            completedAt: updated,
            deliveredAt: updated,
            courierPartner: 'Delhivery',
            trackingId: s(j['replacement_awb_no']),
          )
        : null,
  );
}
