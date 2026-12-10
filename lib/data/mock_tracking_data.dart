import '../core/utils/date_formatter.dart';
import '../models/order_model.dart';
import '../models/tracking_model.dart';

/// Fictional courier used for every simulated shipment and pickup.
const String kMockCourier = 'NexShip Express';

/// Hand-authored tracking matching the Track Order reference.
final Map<String, OrderTracking> _fixtures = {
  'NEX202409230125': OrderTracking(
    orderId: 'NEX202409230125',
    status: OrderStatus.outForDelivery,
    expectedDelivery: DateTime(2024, 9, 24),
    trackingId: 'BLR1234567890',
    courierPartner: kMockCourier,
    stageTimes: {
      TrackingStage.confirmed: DateTime(2024, 9, 23, 9, 41),
      TrackingStage.packed: DateTime(2024, 9, 23, 14, 15),
      TrackingStage.shipped: DateTime(2024, 9, 23, 22, 20),
      TrackingStage.outForDelivery: DateTime(2024, 9, 24, 8, 30),
    },
  ),
};

/// Returns simulated tracking for [order]. Stage timestamps are derived
/// deterministically from the order dates, and only stages the order has
/// actually reached are marked complete — opening the tracking screen never
/// advances an order.
OrderTracking mockTrackingFor(Order order) {
  final fixture = _fixtures[order.id];
  if (fixture != null && fixture.status == order.status) return fixture;

  final placed = order.placedAt;
  final reached = order.status.progressIndex;
  final delivered = order.deliveredAt;

  final times = <TrackingStage, DateTime>{TrackingStage.confirmed: placed};
  if (order.status != OrderStatus.cancelled) {
    if (reached >= 1) {
      times[TrackingStage.packed] = placed.add(
        const Duration(hours: 4, minutes: 34),
      );
    }
    if (reached >= 2) {
      times[TrackingStage.shipped] = placed.add(
        const Duration(days: 1, minutes: 39),
      );
    }
    if (reached >= 3) {
      times[TrackingStage.outForDelivery] = delivered != null
          ? delivered.subtract(const Duration(hours: 5, minutes: 35))
          : placed.add(const Duration(days: 1, hours: 23));
    }
    if (reached >= 4) {
      times[TrackingStage.delivered] =
          delivered ?? placed.add(const Duration(days: 2));
    }
  }

  final digits = order.id.replaceAll(RegExp(r'\D'), '');
  final tail = digits.length > 10
      ? digits.substring(digits.length - 10)
      : digits.padLeft(10, '0');

  return OrderTracking(
    orderId: order.id,
    status: order.status,
    expectedDelivery: delivered ?? DateFormatter.estimate(placed).end,
    trackingId: 'NXS$tail',
    courierPartner: kMockCourier,
    stageTimes: times,
  );
}
