import '../models/exchange_return_model.dart';
import '../models/order_model.dart';
import '../models/request_item_model.dart';
import '../models/request_status_model.dart';
import 'mock_addresses.dart';
import 'mock_orders.dart';
import 'mock_tracking_data.dart';

OrderItem _line(String orderId, String productId) => kMockOrders
    .firstWhere((o) => o.id == orderId)
    .items
    .firstWhere((i) => i.productId == productId);

/// Structured fixtures covering each terminal / processing state shown in the
/// "My Exchanges & Returns" reference. All data is fictional.
final List<ExchangeReturnRequest> kMockExchangeReturns = () {
  final home = kMockAddresses.first;

  final linen = _line('NEX202409200125', 'p_linen_shirt');
  final trousers = _line('NEX202409200125', 'p_regular_trousers');
  final dress = _line('NEX202409150678', 'p_pink_dress');
  final sneakers = _line('NEX202409150678', 'p_classic_sneakers');

  return [
    ExchangeReturnRequest(
      id: 'NEXR202409230125',
      orderId: 'NEX202409200125',
      type: RequestType.exchange,
      items: [
        RequestItem(
          item: linen,
          quantity: 1,
          reason: ReturnReason.sizeTooSmall,
          replacement: const ReplacementVariant(
            color: 'Olive Green',
            size: 'L',
          ),
        ),
      ],
      details:
          'The size is smaller than expected. I would like to exchange for '
          'a larger size.',
      photos: const [],
      pickupAddress: home,
      createdAt: DateTime(2024, 9, 23, 10, 24),
      status: RequestStatus.exchangeCompleted,
      statusTimes: {
        RequestStatus.submitted: DateTime(2024, 9, 23, 10, 24),
        RequestStatus.pickupScheduled: DateTime(2024, 9, 24, 9, 0),
        RequestStatus.pickedUp: DateTime(2024, 9, 25, 11, 30),
        RequestStatus.underReview: DateTime(2024, 9, 26, 10, 0),
        RequestStatus.exchangeCompleted: DateTime(2024, 9, 29, 12, 0),
      },
      refundableP: 0,
      paymentLabel: 'UPI (GPay)',
      pickup: PickupInfo(
        scheduledFor: DateTime(2024, 9, 25, 11, 0),
        pickedUpAt: DateTime(2024, 9, 25, 11, 30),
        partner: kMockCourier,
        trackingId: 'NXS1234567890',
      ),
      completion: CompletionInfo(
        completedAt: DateTime(2024, 9, 29, 12, 0),
        deliveredAt: DateTime(2024, 10, 2, 16, 20),
        courierPartner: kMockCourier,
        trackingId: 'NXS9876543210',
      ),
    ),
    ExchangeReturnRequest(
      id: 'NEXR202409150678',
      orderId: 'NEX202409150678',
      type: RequestType.returnItem,
      items: [
        RequestItem(item: dress, quantity: 1, reason: ReturnReason.poorFit),
      ],
      details: '',
      photos: const [],
      pickupAddress: home,
      createdAt: DateTime(2024, 9, 18, 15, 10),
      status: RequestStatus.refunded,
      statusTimes: {
        RequestStatus.submitted: DateTime(2024, 9, 18, 15, 10),
        RequestStatus.pickupScheduled: DateTime(2024, 9, 18, 18, 0),
        RequestStatus.pickedUp: DateTime(2024, 9, 19, 10, 45),
        RequestStatus.underReview: DateTime(2024, 9, 19, 16, 0),
        RequestStatus.refunded: DateTime(2024, 9, 20, 18, 15),
      },
      refundableP: dress.priceP,
      paymentLabel: 'Credit Card',
      pickup: PickupInfo(
        scheduledFor: DateTime(2024, 9, 19, 10, 0),
        pickedUpAt: DateTime(2024, 9, 19, 10, 45),
        partner: kMockCourier,
        trackingId: 'NXS5551234567',
      ),
      refund: RefundInfo(
        amountP: dress.priceP,
        method: 'Original Payment Method (Credit Card)',
        refundedAt: DateTime(2024, 9, 20, 18, 15),
      ),
    ),
    ExchangeReturnRequest(
      id: 'NEXR202409101112',
      orderId: 'NEX202409200125',
      type: RequestType.returnItem,
      items: [
        RequestItem(
          item: trousers,
          quantity: 1,
          reason: ReturnReason.qualityIssue,
        ),
      ],
      details: 'Stitching came loose near the pocket after one wear.',
      photos: const [],
      pickupAddress: home,
      createdAt: DateTime(2024, 9, 23, 10, 40),
      status: RequestStatus.underReview,
      statusTimes: {
        RequestStatus.submitted: DateTime(2024, 9, 23, 10, 40),
        RequestStatus.pickupScheduled: DateTime(2024, 9, 24, 9, 0),
        RequestStatus.pickedUp: DateTime(2024, 9, 25, 11, 30),
        RequestStatus.underReview: DateTime(2024, 9, 26, 9, 15),
      },
      refundableP: trousers.priceP,
      paymentLabel: 'UPI (GPay)',
      pickup: PickupInfo(
        scheduledFor: DateTime(2024, 9, 25, 11, 0),
        pickedUpAt: DateTime(2024, 9, 25, 11, 30),
        partner: kMockCourier,
        trackingId: 'NXS1234567890',
      ),
    ),
    ExchangeReturnRequest(
      id: 'NEXR202409171001',
      orderId: 'NEX202409150678',
      type: RequestType.returnItem,
      items: [
        RequestItem(
          item: sneakers,
          quantity: 1,
          reason: ReturnReason.changedMind,
        ),
      ],
      details: '',
      photos: const [],
      pickupAddress: home,
      createdAt: DateTime(2024, 9, 17, 12, 5),
      status: RequestStatus.cancelled,
      statusTimes: {
        RequestStatus.submitted: DateTime(2024, 9, 17, 12, 5),
        RequestStatus.cancelled: DateTime(2024, 9, 18, 9, 30),
      },
      refundableP: sneakers.priceP,
      paymentLabel: 'Credit Card',
    ),
  ];
}();
