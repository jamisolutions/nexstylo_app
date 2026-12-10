import 'order_model.dart';

/// One stage of the delivery journey shown on the Track Order timeline.
enum TrackingStage { confirmed, packed, shipped, outForDelivery, delivered }

extension TrackingStageX on TrackingStage {
  String get label {
    switch (this) {
      case TrackingStage.confirmed:
        return 'Order Confirmed';
      case TrackingStage.packed:
        return 'Packed';
      case TrackingStage.shipped:
        return 'Shipped';
      case TrackingStage.outForDelivery:
        return 'Out for Delivery';
      case TrackingStage.delivered:
        return 'Delivered';
    }
  }
}

/// Simulated shipment tracking for an order. Purely mock data — no courier
/// service is contacted. Ready to be replaced by a backend response later.
class OrderTracking {
  final String orderId;
  final OrderStatus status;
  final DateTime? expectedDelivery;
  final String trackingId;
  final String courierPartner;

  /// Timestamp for every stage that has been reached. Stages missing from the
  /// map are pending.
  final Map<TrackingStage, DateTime> stageTimes;

  /// Courier scan events, newest first (real tracking only).
  final List<TrackingScan> scans;

  const OrderTracking({
    required this.orderId,
    required this.status,
    required this.expectedDelivery,
    required this.trackingId,
    required this.courierPartner,
    required this.stageTimes,
    this.scans = const [],
  });

  bool isCompleted(TrackingStage stage) => stageTimes.containsKey(stage);

  /// The latest stage reached (the "current" stage).
  TrackingStage get currentStage {
    var current = TrackingStage.confirmed;
    for (final s in TrackingStage.values) {
      if (stageTimes.containsKey(s)) current = s;
    }
    return current;
  }
}

/// One courier scan ("Shipment picked up", "Out for delivery", ...).
class TrackingScan {
  final String title;
  final String location;
  final String note;
  final DateTime? at;
  const TrackingScan({
    required this.title,
    this.location = '',
    this.note = '',
    this.at,
  });
}

/// Builds [OrderTracking] from Delhivery's `track-shipment` response
/// (`data.ShipmentData[0].Shipment`). Returns null when it carries no
/// shipment.
OrderTracking? orderTrackingFromApi(Order order, Map<String, dynamic> body) {
  final data = body['data'];
  final list = data is Map ? data['ShipmentData'] : null;
  if (list is! List || list.isEmpty || list.first is! Map) return null;
  final first = Map<String, dynamic>.from(list.first as Map);
  final shipment = first['Shipment'];
  if (shipment is! Map) return null;
  final sh = Map<String, dynamic>.from(shipment);

  DateTime? dt(dynamic v) => DateTime.tryParse('$v'.trim())?.toLocal();
  String str(dynamic v) => v == null ? '' : '$v'.trim();

  final scans = <TrackingScan>[];
  for (final e in (sh['Scans'] is List ? sh['Scans'] as List : const [])) {
    final d = e is Map ? e['ScanDetail'] : null;
    if (d is! Map) continue;
    scans.add(
      TrackingScan(
        title: str(d['Scan']).isEmpty ? str(d['Instructions']) : str(d['Scan']),
        location: str(d['ScannedLocation']),
        note: str(d['Instructions']),
        at: dt(d['ScanDateTime']),
      ),
    );
  }
  scans.sort(
    (a, b) => (b.at ?? DateTime(2000)).compareTo(a.at ?? DateTime(2000)),
  );

  // Earliest scan that reached each stage.
  DateTime? earliest(bool Function(String text) test) {
    DateTime? best;
    for (final s in scans) {
      final text = '${s.title} ${s.note}'.toLowerCase();
      if (s.at != null &&
          test(text) &&
          (best == null || s.at!.isBefore(best))) {
        best = s.at;
      }
    }
    return best;
  }

  final times = <TrackingStage, DateTime>{
    TrackingStage.confirmed: order.placedAt,
  };
  if (order.packedAt != null) times[TrackingStage.packed] = order.packedAt!;
  final shipped = earliest(
    (t) =>
        t.contains('in transit') ||
        t.contains('picked up') ||
        t.contains('dispatched from') ||
        t.contains('reached'),
  );
  if (shipped != null) times[TrackingStage.shipped] = shipped;
  final ofd = earliest((t) => t.contains('out for delivery'));
  if (ofd != null) times[TrackingStage.outForDelivery] = ofd;
  final delivered =
      order.deliveredAt ?? earliest((t) => t.contains('delivered'));
  if (order.status == OrderStatus.delivered && delivered != null) {
    times[TrackingStage.delivered] = delivered;
  }
  // Never show a stage as pending once the order is past it.
  final reached = order.status.progressIndex;
  for (final s in TrackingStage.values) {
    if (s.index <= reached && !times.containsKey(s)) {
      times[s] = order.packedAt ?? order.placedAt;
    }
  }

  return OrderTracking(
    orderId: order.id,
    status: order.status,
    expectedDelivery:
        dt(sh['ExpectedDeliveryDate']) ?? dt(sh['PromisedDeliveryDate']),
    trackingId: str(sh['AWB']).isEmpty ? order.awb : str(sh['AWB']),
    courierPartner: 'Delhivery',
    stageTimes: times,
    scans: scans,
  );
}

/// What the Track Order screen shows before (or without) a courier response:
/// stages reached by the order's own status, no invented times.
OrderTracking orderTrackingFromOrder(Order order) {
  final times = <TrackingStage, DateTime>{
    TrackingStage.confirmed: order.placedAt,
  };
  if (order.status != OrderStatus.cancelled) {
    final reached = order.status.progressIndex;
    if (reached >= 1) {
      times[TrackingStage.packed] = order.packedAt ?? order.placedAt;
    }
    if (reached >= 4 && order.deliveredAt != null) {
      times[TrackingStage.delivered] = order.deliveredAt!;
    }
  }
  return OrderTracking(
    orderId: order.id,
    status: order.status,
    expectedDelivery: null,
    trackingId: order.hasShipment ? order.awb : '—',
    courierPartner: 'Delhivery',
    stageTimes: times,
  );
}
