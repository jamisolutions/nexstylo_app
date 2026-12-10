import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/models/api/request_mapper.dart';
import 'package:nexstylo/models/order_model.dart';
import 'package:nexstylo/models/request_status_model.dart';
import 'package:nexstylo/services/returns_api.dart';

Order _order(String status) => Order.fromApi({
  '_id': 'o1',
  'delivery_id': 'NX100',
  'status': status,
  'createdAt': '2026-12-01T10:00:00Z',
  'returnRequestedAt': '2026-12-05T10:00:00Z',
  'returnReason': 'damaged',
  'return_awb_no': 'RWB1',
  'totalAmount': 999,
  'product_details': [
    {
      '_id': 'p1',
      'product_id': 'M1',
      'name': 'Oxford Shirt',
      'size': 'M',
      'sale_price': 999,
      'regular_price': 1199,
      'line_item_id': 'L1',
      'mainimage': 'products/m1.jpg',
    },
  ],
});

void main() {
  test('reason keys map both ways', () {
    expect(apiReasonKey(ReturnReason.sizeTooLarge), 'size_fit');
    expect(apiReasonKey(ReturnReason.qualityIssue), 'damaged');
    expect(apiReasonKey(ReturnReason.other), 'other');
    for (final k in kApiReturnReasons.keys) {
      expect(
        kApiReturnReasons.containsKey(apiReasonKey(reasonFromApiKey(k))),
        isTrue,
      );
    }
  });

  test('a return on the order becomes a request', () {
    final r = returnRequestFromOrder(_order('Return Pickup Scheduled'))!;
    expect(r.id, 'RET-NX100');
    expect(r.status, RequestStatus.pickupScheduled);
    expect(r.items.single.reason, ReturnReason.damaged);
    expect(r.refundableP, 99900);
    expect(returnRequestFromOrder(_order('Delivered')), isNull);
    expect(
      returnRequestFromOrder(_order('Return Completed'))!.status,
      RequestStatus.refunded,
    );
  });

  test('exchange documents map to requests', () {
    final order = _order('Delivered');
    final r = exchangeRequestFromApi(
      {
        '_id': 'ex1',
        'order_id': 'o1',
        'line_item_id': 'L1',
        'status': 'Return In Transit',
        'createdAt': '2026-12-06T10:00:00Z',
        'original': {'name': 'Oxford Shirt', 'size': 'M', 'price': 999},
        'requested': {'size': 'L'},
      },
      [order],
    )!;
    expect(r.isExchange, isTrue);
    expect(r.status, RequestStatus.pickedUp);
    expect(r.items.single.replacement!.size, 'L');
    expect(r.orderId, 'NX100');
    expect(exchangeRequestFromApi({'order_id': 'zzz'}, [order]), isNull);
  });

  test('exchange eligibility parses sizes in stock', () {
    final e = ExchangeEligibility.fromApi({
      'item': {'name': 'Shirt', 'size': 'M', 'price': 999, 'combo': null},
      'availableSizes': [
        {'size': 'L', 'stock': 3},
        {'size': 'S', 'stock': 0},
      ],
    });
    expect(e.availableSizes, {'L': 3, 'S': 0});
    expect(e.combo, isNull);
  });
}
