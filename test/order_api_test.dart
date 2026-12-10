import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/models/order_model.dart';
import 'package:nexstylo/models/tracking_model.dart';
import 'package:nexstylo/providers/auth_provider.dart';
import 'package:nexstylo/providers/order_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/fake_backend.dart';

Map<String, dynamic> unit(String line, String size) => {
  '_id': 'db-M1',
  'product_id': 'M1',
  'name': 'Oxford Shirt',
  'regular_price': 1199,
  'sale_price': 999,
  'mainimage': 'products/M1.jpg',
  'size': size,
  'line_item_id': line,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<(FakeBackend, OrderProvider)> setup() async {
    final fake = FakeBackend();
    final api = fake.api();
    await AuthProvider(
      api: api,
    ).loginWithPassword('priya@example.com', 'Secret@123');
    fake.orderRows.addAll([
      {
        '_id': 'o1',
        'delivery_id': 'NEX1',
        'status': 'In Transit',
        'awb_no': 'AWB1',
        'totalAmount': 1798,
        'coinDiscount': 100,
        'createdAt': '2026-12-08T08:00:00.000Z',
        'updatedAt': '2026-12-09T08:00:00.000Z',
        'product_details': [unit('l1', 'M'), unit('l2', 'M'), unit('l3', 'L')],
        'paymentDetails': [
          {'paymentStatus': 'Completed'},
        ],
        'address': {
          '_id': 'a1',
          'name': 'Priya',
          'addresstype': 'Home',
          'mobile': 9876543210,
          'address': '12 MG Road',
          'village': 'Indiranagar',
          'district': 'Bengaluru',
          'state': 'Karnataka',
          'pincode': 560038,
        },
      },
      {
        '_id': 'o2',
        'delivery_id': 'NEX2',
        'status': 'Delivered',
        'awb_no': 'AWB2',
        'totalAmount': 999,
        'createdAt': '2026-11-01T08:00:00.000Z',
        'deliveredAt': '2026-11-05T08:00:00.000Z',
        'product_details': [unit('l4', 'M')],
        'paymentDetails': [],
      },
    ]);
    return (fake, OrderProvider(remote: true, api: api));
  }

  test(
    'orders: mapped from get-user-orders, units grouped into lines',
    () async {
      final (_, orders) = await setup();
      await orders.loadFromServer();
      expect(orders.orders.map((o) => o.id), ['NEX1', 'NEX2']);
      final o = orders.byId('NEX1')!;
      expect(o.status, OrderStatus.shipped);
      expect(o.items.length, 2); // M x2, L x1
      expect(o.items.first.quantity, 2);
      expect(o.items.first.lineItemIds, ['l1', 'l2']);
      expect(o.price.totalPayableP, 179800);
      expect(o.coinDiscountP, 10000);
      expect(o.isPaid, isTrue);
      expect(o.canCancel, isTrue);
      expect(o.address.pincode, '560038');
      final d = orders.byId('NEX2')!;
      expect(d.status, OrderStatus.delivered);
      expect(d.canCancel, isFalse);
      expect(d.deliveredAt, isNotNull);
    },
  );

  test(
    'orders: tracking uses courier scans; cancel goes to the server',
    () async {
      final (fake, orders) = await setup();
      await orders.loadFromServer();
      final t = await orders.trackOrder(orders.byId('NEX1')!);
      expect(t.trackingId, 'AWB1');
      expect(t.scans.first.title, 'In Transit'); // newest first
      expect(t.expectedDelivery, isNotNull);
      expect(t.isCompleted(TrackingStage.shipped), isTrue);

      final cancelled = await orders.cancelOrder(
        'NEX1',
        reason: 'Changed mind',
      );
      expect(cancelled!.status, OrderStatus.cancelled);
      expect(fake.orderRows.first['status'], 'Shipment Cancelled');

      expect(await orders.cancelOrder('NEX2', reason: 'x'), isNull);
      orders.resetAccount();
      expect(orders.orders, isEmpty);
    },
  );
}
