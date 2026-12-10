import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nexstylo/data/mock_products.dart';
import 'package:nexstylo/models/checkout_model.dart';
import 'package:nexstylo/providers/cart_provider.dart';
import 'package:nexstylo/providers/checkout_provider.dart';
import 'package:nexstylo/providers/order_provider.dart';
import 'package:nexstylo/providers/product_provider.dart';
import 'package:nexstylo/providers/wishlist_provider.dart';
import 'package:nexstylo/core/utils/validators.dart';
import 'package:nexstylo/models/order_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Product listing & category selection', () {
    test('catalogue is non-empty', () {
      expect(
        kMockProducts.length,
        29,
      ); // 17 + 3 Trendy Tops + 9 search/category items
    });

    test('category filter narrows results', () {
      final p = ProductProvider();
      final total = p.resultCount;
      p.setCategory('Dresses');
      expect(p.resultCount, lessThan(total));
      expect(p.filtered.every((x) => x.categories.contains('Dresses')), isTrue);
    });

    test('sort by price low to high orders ascending', () {
      final p = ProductProvider();
      p.setSort(SortOption.priceLowHigh);
      final prices = p.filtered.map((x) => x.priceP).toList();
      final sorted = [...prices]..sort();
      expect(prices, sorted);
    });

    test('price bucket filter works', () {
      final p = ProductProvider();
      p.applyFilters(priceBucket: PriceBucket.under1k);
      expect(p.filtered.every((x) => x.priceP < 100000), isTrue);
    });
  });

  group('Product variant selection', () {
    test('unavailable variants are reported', () {
      final linen = productById('p_linen_shirt')!;
      expect(linen.isVariantAvailable('Pink', 'XXL'), isFalse);
      expect(linen.isVariantAvailable('Beige', 'M'), isTrue);
    });
  });

  group('Wishlist', () {
    test('toggle adds and removes', () {
      final w = WishlistProvider();
      final product = kMockProducts.first;
      expect(w.contains(product.id), isFalse);
      w.toggle(product);
      expect(w.contains(product.id), isTrue);
      w.toggle(product);
      expect(w.contains(product.id), isFalse);
    });
  });

  group('Cart', () {
    test('add to bag increments item count', () {
      final cart = CartProvider();
      final p = productById('p_polo_tshirt')!;
      cart.add(p, 'Black', 'M');
      expect(cart.itemCount, 1);
      expect(cart.lineCount, 1);
    });

    test('same variant merges, different variant is a separate line', () {
      final cart = CartProvider();
      final p = productById('p_polo_tshirt')!;
      cart.add(p, 'Black', 'M');
      cart.add(p, 'Black', 'M');
      cart.add(p, 'Black', 'L');
      expect(cart.lineCount, 2);
      expect(cart.itemCount, 3);
    });

    test('quantity increment / decrement respects bounds', () {
      final cart = CartProvider();
      final p = productById('p_polo_tshirt')!;
      cart.add(p, 'Black', 'M');
      final id = cart.items.first.lineId;
      cart.increment(id);
      expect(cart.items.first.quantity, 2);
      cart.decrement(id);
      cart.decrement(id); // cannot go below 1
      expect(cart.items.first.quantity, 1);
    });

    test('remove deletes the line item', () {
      final cart = CartProvider();
      final p = productById('p_polo_tshirt')!;
      cart.add(p, 'Black', 'M');
      cart.remove(cart.items.first.lineId);
      expect(cart.isEmpty, isTrue);
    });

    test('three-item fixture totals are mathematically consistent', () {
      final cart = CartProvider();
      cart.loadTestFixture();
      final b = cart.breakdown;
      expect(b.itemCount, 3);
      expect(b.totalMrpP, 629700); // 1999 + 1799 + 2499
      expect(b.subtotalP, 439700); // 1499 + 1299 + 1599
      expect(b.productDiscountP, 190000);
      expect(b.freeShipping, isTrue);
      expect(b.totalPayableP, 439700);
    });
  });

  group('Coupons', () {
    test('invalid code is rejected', () {
      final cart = CartProvider();
      cart.loadTestFixture();
      final r = cart.applyCoupon('BOGUS');
      expect(r.success, isFalse);
      expect(cart.appliedCoupon, isNull);
    });

    test('NEX200 applies ₹200 off and updates payable', () {
      final cart = CartProvider();
      cart.loadTestFixture();
      final r = cart.applyCoupon('NEX200');
      expect(r.success, isTrue);
      expect(cart.breakdown.couponDiscountP, 20000);
      expect(cart.breakdown.totalPayableP, 419700);
    });

    test('duplicate coupon is prevented', () {
      final cart = CartProvider();
      cart.loadTestFixture();
      cart.applyCoupon('NEX200');
      final r = cart.applyCoupon('NEX200');
      expect(r.success, isFalse);
    });

    test('NEX5 ineligible below ₹3,000 threshold', () {
      final cart = CartProvider();
      final p = productById('p_black_tee')!; // ₹799
      cart.add(p, 'Black', 'M');
      final r = cart.applyCoupon('NEX5');
      expect(r.success, isFalse);
    });

    test('coupon is dropped when cart no longer qualifies', () {
      final cart = CartProvider();
      cart.loadTestFixture();
      cart.applyCoupon('NEX200');
      // Remove items until below ₹2,499 threshold.
      for (final item in cart.items.toList()) {
        cart.remove(item.lineId);
      }
      expect(cart.appliedCoupon, isNull);
    });
  });

  group('Pricing service', () {
    test('shipping is charged below the free-delivery threshold', () {
      final cart = CartProvider();
      final cap = productById('p_cap')!; // ₹699
      cart.add(cap, 'Black', 'One Size');
      final b = cart.breakdown;
      expect(b.freeShipping, isFalse);
      expect(b.shippingP, PricingService.shippingChargeP);
      expect(b.totalPayableP, 69900 + PricingService.shippingChargeP);
    });
  });

  group('Address validation', () {
    test('pincode validation', () {
      expect(Validators.isPincode('560038'), isTrue);
      expect(Validators.isPincode('12345'), isFalse);
      expect(Validators.isPincode('012345'), isFalse);
    });

    test('phone validation', () {
      expect(Validators.phone('9876543210'), isNull);
      expect(Validators.phone('12345'), isNotNull);
    });

    test('name validation', () {
      expect(Validators.name('Rohit'), isNull);
      expect(Validators.name(''), isNotNull);
    });
  });

  group('Checkout flow', () {
    test('startFromCart copies items and carries the coupon', () {
      final cart = CartProvider();
      cart.loadTestFixture();
      cart.applyCoupon('NEX200');
      final checkout = CheckoutProvider();
      checkout.startFromCart(cart);
      expect(checkout.checkoutItems.length, 3);
      expect(checkout.coupon?.code, 'NEX200');
      expect(checkout.breakdown.couponDiscountP, 20000);
    });

    test('startBuyNow isolates a single item', () {
      final cart = CartProvider();
      cart.loadTestFixture();
      final checkout = CheckoutProvider();
      checkout.startBuyNow(cart.items.first);
      expect(checkout.checkoutItems.length, 1);
    });

    test('default address is pre-selected', () {
      final checkout = CheckoutProvider();
      expect(checkout.selectedAddress, isNotNull);
      expect(checkout.selectedAddress!.isDefault, isTrue);
    });
  });

  group('Order placement & history', () {
    test('placing an order generates a confirmed order with NEX id', () async {
      final cart = CartProvider();
      cart.loadTestFixture();
      final checkout = CheckoutProvider();
      checkout.startFromCart(cart);
      final orders = OrderProvider();
      final before = orders.orders.length;

      final order = await orders.placeOrder(
        items: checkout.checkoutItems,
        address: checkout.selectedAddress!,
        paymentLabel: checkout.selectedPaymentMethod.orderLabel,
        price: checkout.breakdown,
      );

      expect(order.id, startsWith('NEX'));
      expect(order.status, OrderStatus.confirmed);
      expect(orders.orders.length, before + 1);
      expect(orders.orders.first.id, order.id); // newest first
    });

    test('duplicate submission is prevented by the placing guard', () {
      final checkout = CheckoutProvider();
      expect(checkout.beginPlacing(), isTrue);
      expect(checkout.beginPlacing(), isFalse);
      checkout.endPlacing();
      expect(checkout.beginPlacing(), isTrue);
    });

    test('status filter counts are consistent', () {
      final orders = OrderProvider();
      final all = orders.countFor(OrderFilter.all);
      final active = orders.countFor(OrderFilter.active);
      final delivered = orders.countFor(OrderFilter.delivered);
      final cancelled = orders.countFor(OrderFilter.cancelled);
      expect(active + delivered + cancelled, all);
    });

    test('search filters the visible orders', () {
      final orders = OrderProvider();
      orders.setSearch('NEX202409230125');
      expect(orders.visibleOrders.length, 1);
      orders.setSearch('zzzzz-no-match');
      expect(orders.visibleOrders, isEmpty);
    });
  });

  group('Local persistence', () {
    test('cart survives a reload', () async {
      final cart = CartProvider();
      cart.add(productById('p_polo_tshirt')!, 'Black', 'M');
      await Future.delayed(const Duration(milliseconds: 50));

      final reloaded = CartProvider();
      await reloaded.load();
      expect(reloaded.itemCount, 1);
    });

    test('placed orders survive a reload', () async {
      final orders = OrderProvider();
      final cart = CartProvider()..loadTestFixture();
      final checkout = CheckoutProvider()..startFromCart(cart);
      await orders.placeOrder(
        items: checkout.checkoutItems,
        address: checkout.selectedAddress!,
        paymentLabel: 'COD',
        price: checkout.breakdown,
      );
      await Future.delayed(const Duration(milliseconds: 50));

      final reloaded = OrderProvider();
      await reloaded.load();
      // Reloaded placed order appears ahead of the mock seed orders.
      expect(
        reloaded.orders.length,
        greaterThan(kMockProducts.isEmpty ? 0 : 4),
      );
    });
  });
}
