import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/core/network/api_client.dart';
import 'package:nexstylo/models/api/media_dtos.dart';
import 'package:nexstylo/models/api/product_mapper.dart';
import 'package:nexstylo/providers/auth_provider.dart';
import 'package:nexstylo/providers/cart_provider.dart';
import 'package:nexstylo/providers/wishlist_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/fake_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final shirt = productFromApi(
    ApiProductSummary.fromJson({
      '_id': 'db-M1',
      'product_id': 'M1',
      'name': 'Oxford Shirt',
      'regular_price': 1199,
      'sale_price': 999,
      'mainimage': 'products/M1.jpg',
      'gender': 'Male',
    }),
  );

  Future<(FakeBackend, ApiClient)> signedIn() async {
    final fake = FakeBackend();
    final api = fake.api();
    await AuthProvider(
      api: api,
    ).loginWithPassword('priya@example.com', 'Secret@123');
    return (fake, api);
  }

  test(
    'cart: add, change quantity/size, remove — all through the server',
    () async {
      final (fake, api) = await signedIn();
      final cart = CartProvider(remote: true, api: api);

      expect(await cart.addItem(shirt, 'Navy', 'M', quantity: 2), isNull);
      expect(cart.items.length, 1);
      final line = cart.items.single;
      expect(line.serverId, 'cart1');
      expect(line.size, 'M');
      expect(line.quantity, 2);
      expect(line.stock, 3);
      expect(line.sizeStock, {'M': 3, 'L': 3});
      expect(line.color, isEmpty); // the backend cart has no colour
      expect(line.product.dbId, 'db-M1'); // product id, not the cart-row id
      expect(line.product.priceP, 99900);
      expect(cart.itemCount, 2);

      // Adding the same product again bumps quantity / changes size.
      expect(await cart.addItem(shirt, 'Navy', 'L'), isNull);
      expect(cart.items.single.size, 'L');
      expect(cart.items.single.quantity, 1);
      expect(await cart.addItem(shirt, 'Navy', 'L'), isNull);
      expect(cart.items.single.quantity, 2);

      // Quantity is capped at the stock (3) client-side.
      cart.increment(cart.items.single.lineId);
      cart.increment(cart.items.single.lineId);
      expect(cart.items.single.quantity, 3);
      await Future<void>.delayed(Duration.zero);
      expect(fake.cartRows.single['quantity'], 3);

      cart.decrement(cart.items.single.lineId);
      await Future<void>.delayed(Duration.zero);
      expect(fake.cartRows.single['quantity'], 2);

      cart.remove(cart.items.single.lineId);
      await Future<void>.delayed(Duration.zero);
      expect(cart.items, isEmpty);
      expect(fake.cartRows, isEmpty);
    },
  );

  test('cart: server rejection is returned and the cart reloaded', () async {
    final (_, api) = await signedIn();
    final cart = CartProvider(remote: true, api: api);
    final msg = await cart.addItem(shirt, 'Navy', 'M', quantity: 5);
    // add-to-cart succeeds, then the quantity update is refused (stock 3).
    expect(msg, contains('Only 3 left'));
  });

  test(
    'cart: signed out gets the server message; reset forgets items',
    () async {
      final fake = FakeBackend(); // no session
      final cart = CartProvider(remote: true, api: fake.api());
      expect(await cart.addItem(shirt, 'Navy', 'M'), 'Unauthorized');
      expect(cart.items, isEmpty);

      final (fake2, api2) = await signedIn();
      final c2 = CartProvider(remote: true, api: api2);
      await c2.addItem(shirt, 'Navy', 'M');
      c2.reset();
      expect(c2.items, isEmpty);
      expect(fake2.cartRows.length, 1); // the server keeps it
      await c2.loadFromServer();
      expect(c2.items.length, 1);
    },
  );

  test('wishlist: toggle goes through add-to-favourite and reloads', () async {
    final (fake, api) = await signedIn();
    final w = WishlistProvider(remote: true, api: api);
    expect(w.count, 0); // no fake default items

    w.toggle(shirt);
    expect(w.contains('M1'), isTrue); // optimistic
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(fake.favouriteSkus, ['M1']);
    expect(w.items.single.id, 'M1');

    w.remove('M1');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(fake.favouriteSkus, isEmpty);
    expect(w.count, 0);

    // The server list wins on load.
    fake.favouriteSkus.addAll(['A1', 'A2']);
    await w.loadFromServer();
    expect(w.items.map((p) => p.id), ['A2', 'A1']); // newest first
    w.reset();
    expect(w.count, 0);
  });

  test('wishlist: signed out change is rolled back', () async {
    final fake = FakeBackend();
    final w = WishlistProvider(remote: true, api: fake.api());
    w.toggle(shirt);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(w.lastError, 'Unauthorized');
  });

  final dress = productFromApi(
    ApiProductSummary.fromJson({
      '_id': 'db-F1',
      'product_id': 'F1',
      'name': 'Floral Dress',
      'regular_price': 1799,
      'sale_price': 1499,
      'mainimage': 'products/F1.jpg',
      'gender': 'Female',
    }),
  );

  test(
    'coupons: validated by check-coupon, scoped to eligible products',
    () async {
      final (fake, api) = await signedIn();
      final cart = CartProvider(remote: true, api: api);
      expect(
        (await cart.applyCouponAsync('SAVE10')).message,
        'Add items to your bag first',
      );
      await cart.addItem(shirt, '', 'M'); // ₹999
      expect(cart.breakdown.shippingP, 0); // the backend has no shipping fee

      // Percentage coupon, capped at ₹150 by the server's maxDiscount.
      var r = await cart.applyCouponAsync('save10');
      expect(r.success, isTrue, reason: r.message);
      expect(cart.appliedCoupon!.code, 'SAVE10');
      expect(cart.breakdown.couponDiscountP, 9990); // 10% of 999
      await cart.addItem(
        dress,
        '',
        'M',
      ); // fake cart rows price every product at ₹999
      expect(cart.breakdown.subtotalP, 199800);
      expect(cart.breakdown.couponDiscountP, 15000); // capped
      expect(cart.breakdown.totalPayableP, 199800 - 15000);

      // Server rejections come back as messages; the applied coupon stays.
      expect(
        (await cart.applyCouponAsync('EXPIRED')).message,
        'Coupon has expired',
      );
      expect(
        (await cart.applyCouponAsync('NOPE')).message,
        'Invalid coupon code',
      );
      expect(cart.appliedCoupon!.code, 'SAVE10');

      // Flat coupon only on eligible lines (the shirt); replaces the other one.
      r = await cart.applyCouponAsync('SHIRT200');
      expect(r.success, isTrue);
      expect(cart.appliedCoupon!.eligibleSkus, {'M1'});
      expect(cart.breakdown.couponDiscountP, 20000);

      // Removing the only eligible product makes the coupon go away.
      cart.remove(cart.items.firstWhere((i) => i.product.id == 'M1').lineId);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(cart.appliedCoupon, isNull);
      expect(
        (await cart.applyCouponAsync('SHIRT200')).message,
        'Coupon not applicable for selected products',
      );
      expect(fake.calls.where((c) => c == 'POST check-coupon'), isNotEmpty);
    },
  );
}
