import 'address_model.dart';
import 'request_item_model.dart';
import 'request_status_model.dart';

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

/// Simulated pickup booking for a request.
class PickupInfo {
  final DateTime scheduledFor;
  final DateTime? pickedUpAt;
  final String partner;
  final String? trackingId;

  const PickupInfo({
    required this.scheduledFor,
    required this.partner,
    this.pickedUpAt,
    this.trackingId,
  });

  PickupInfo copyWith({DateTime? pickedUpAt}) => PickupInfo(
    scheduledFor: scheduledFor,
    partner: partner,
    trackingId: trackingId,
    pickedUpAt: pickedUpAt ?? this.pickedUpAt,
  );

  Map<String, dynamic> toJson() => {
    'scheduledFor': scheduledFor.toIso8601String(),
    'pickedUpAt': pickedUpAt?.toIso8601String(),
    'partner': partner,
    'trackingId': trackingId,
  };

  factory PickupInfo.fromJson(Map<String, dynamic> j) => PickupInfo(
    scheduledFor: DateTime.parse(j['scheduledFor'] as String),
    pickedUpAt: _date(j['pickedUpAt']),
    partner: j['partner'] as String,
    trackingId: j['trackingId'] as String?,
  );
}

/// Delivery of the replacement item once an exchange completes (simulated).
class CompletionInfo {
  final DateTime completedAt;
  final DateTime deliveredAt;
  final String courierPartner;
  final String trackingId;

  const CompletionInfo({
    required this.completedAt,
    required this.deliveredAt,
    required this.courierPartner,
    required this.trackingId,
  });

  Map<String, dynamic> toJson() => {
    'completedAt': completedAt.toIso8601String(),
    'deliveredAt': deliveredAt.toIso8601String(),
    'courierPartner': courierPartner,
    'trackingId': trackingId,
  };

  factory CompletionInfo.fromJson(Map<String, dynamic> j) => CompletionInfo(
    completedAt: DateTime.parse(j['completedAt'] as String),
    deliveredAt: DateTime.parse(j['deliveredAt'] as String),
    courierPartner: j['courierPartner'] as String,
    trackingId: j['trackingId'] as String,
  );
}

/// Simulated refund. No money is moved — this is display data only.
class RefundInfo {
  final int amountP;
  final String method;
  final DateTime refundedAt;

  const RefundInfo({
    required this.amountP,
    required this.method,
    required this.refundedAt,
  });

  Map<String, dynamic> toJson() => {
    'amountP': amountP,
    'method': method,
    'refundedAt': refundedAt.toIso8601String(),
  };

  factory RefundInfo.fromJson(Map<String, dynamic> j) => RefundInfo(
    amountP: j['amountP'] as int,
    method: j['method'] as String,
    refundedAt: DateTime.parse(j['refundedAt'] as String),
  );
}

/// A submitted exchange / return request (mock, stored locally).
class ExchangeReturnRequest {
  final String id;
  final String orderId;
  final RequestType type;
  final List<RequestItem> items;
  final String details;

  /// Local file references of attached photos. Never uploaded.
  final List<String> photos;
  final Address pickupAddress;
  final DateTime createdAt;
  final RequestStatus status;

  /// When each status was reached.
  final Map<RequestStatus, DateTime> statusTimes;
  final PickupInfo? pickup;
  final CompletionInfo? completion;
  final RefundInfo? refund;

  /// Refund amount allocated to the returned units (price paid minus their
  /// share of order-level coupon discounts). Zero for exchanges.
  final int refundableP;

  /// Payment method of the original order, used as the refund destination.
  final String paymentLabel;

  const ExchangeReturnRequest({
    required this.id,
    required this.orderId,
    required this.type,
    required this.items,
    required this.details,
    required this.photos,
    required this.pickupAddress,
    required this.createdAt,
    required this.status,
    required this.statusTimes,
    required this.refundableP,
    required this.paymentLabel,
    this.pickup,
    this.completion,
    this.refund,
  });

  bool get isExchange => type == RequestType.exchange;

  RequestItem get primaryItem => items.first;

  int get totalQuantity => items.fold(0, (s, i) => s + i.quantity);

  /// Time the current status was reached.
  DateTime get statusDate => statusTimes[status] ?? createdAt;

  ExchangeReturnRequest copyWith({
    RequestStatus? status,
    Map<RequestStatus, DateTime>? statusTimes,
    PickupInfo? pickup,
    CompletionInfo? completion,
    RefundInfo? refund,
  }) => ExchangeReturnRequest(
    id: id,
    orderId: orderId,
    type: type,
    items: items,
    details: details,
    photos: photos,
    pickupAddress: pickupAddress,
    createdAt: createdAt,
    status: status ?? this.status,
    statusTimes: statusTimes ?? this.statusTimes,
    refundableP: refundableP,
    paymentLabel: paymentLabel,
    pickup: pickup ?? this.pickup,
    completion: completion ?? this.completion,
    refund: refund ?? this.refund,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'orderId': orderId,
    'type': type.name,
    'items': items.map((i) => i.toJson()).toList(),
    'details': details,
    'photos': photos,
    'pickupAddress': pickupAddress.toJson(),
    'createdAt': createdAt.toIso8601String(),
    'status': status.name,
    'statusTimes': statusTimes.map(
      (k, v) => MapEntry(k.name, v.toIso8601String()),
    ),
    'refundableP': refundableP,
    'paymentLabel': paymentLabel,
    'pickup': pickup?.toJson(),
    'completion': completion?.toJson(),
    'refund': refund?.toJson(),
  };

  factory ExchangeReturnRequest.fromJson(
    Map<String, dynamic> j,
  ) => ExchangeReturnRequest(
    id: j['id'] as String,
    orderId: j['orderId'] as String,
    type: RequestTypeX.fromKey(j['type'] as String),
    items: (j['items'] as List)
        .map((e) => RequestItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    details: j['details'] as String? ?? '',
    photos: (j['photos'] as List? ?? const []).cast<String>(),
    pickupAddress: Address.fromJson(j['pickupAddress'] as Map<String, dynamic>),
    createdAt: DateTime.parse(j['createdAt'] as String),
    status: RequestStatusX.fromKey(j['status'] as String),
    statusTimes: (j['statusTimes'] as Map<String, dynamic>? ?? const {}).map(
      (k, v) =>
          MapEntry(RequestStatusX.fromKey(k), DateTime.parse(v as String)),
    ),
    refundableP: j['refundableP'] as int? ?? 0,
    paymentLabel: j['paymentLabel'] as String? ?? '',
    pickup: j['pickup'] == null
        ? null
        : PickupInfo.fromJson(j['pickup'] as Map<String, dynamic>),
    completion: j['completion'] == null
        ? null
        : CompletionInfo.fromJson(j['completion'] as Map<String, dynamic>),
    refund: j['refund'] == null
        ? null
        : RefundInfo.fromJson(j['refund'] as Map<String, dynamic>),
  );
}
