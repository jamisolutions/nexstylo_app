import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nexstylo/core/routes/app_router.dart';
import 'package:nexstylo/core/routes/app_routes.dart';
import 'package:nexstylo/core/theme/app_theme.dart';
import 'package:nexstylo/data/mock_orders.dart';
import 'package:nexstylo/data/mock_products.dart';
import 'package:nexstylo/models/order_model.dart';
import 'package:nexstylo/providers/auth_provider.dart';
import 'package:nexstylo/providers/cart_provider.dart';
import 'package:nexstylo/providers/checkout_provider.dart';
import 'package:nexstylo/providers/coupon_provider.dart';
import 'package:nexstylo/providers/exchange_return_provider.dart';
import 'package:nexstylo/providers/notification_provider.dart';
import 'package:nexstylo/providers/order_provider.dart';
import 'package:nexstylo/providers/product_provider.dart';
import 'package:nexstylo/providers/profile_provider.dart';
import 'package:nexstylo/providers/review_provider.dart';
import 'package:nexstylo/providers/seller_provider.dart';
import 'package:nexstylo/providers/wallet_provider.dart';
import 'package:nexstylo/providers/wishlist_provider.dart';
import 'package:nexstylo/services/payment_service.dart';
import 'package:nexstylo/widgets/orders/order_flow_widgets.dart';

/// Cancel Order → Order Cancelled, Cancellation Successful, Return Request,
/// Payment Failed (retry / other method) and Seller Details.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PaymentService.delay = Duration.zero;
    PaymentService.failNextPayment.value = false;
    ExchangeReturnProvider.submitDelay = Duration.zero;
  });

  /// The confirmed, paid seed order (Solid Crew Neck T-Shirt).
  Order crewOrder() => kMockOrders.firstWhere(
    (o) => o.items.first.productId == 'p_tee_solid_crew',
  );
  final recentDelivered = kMockOrders.first;

  Future<Order> failedOrder(
    OrderProvider orders, {
    String label = 'UPI (GPay)',
  }) {
    final cart = CartProvider()..loadTestFixture();
    final checkout = CheckoutProvider()..startFromCart(cart);
    return orders.placeOrder(
      items: checkout.checkoutItems,
      address: checkout.selectedAddress!,
      paymentLabel: label,
      price: checkout.breakdown,
      paymentStatus: PaymentStatus.failed,
      paymentFailureReason: PaymentService.bankDeclined,
    );
  }

  group('OrderProvider — cancellation', () {
    test(
      'cancels a paid order once, saves reason and initiates refund',
      () async {
        final orders = OrderProvider();
        final id = crewOrder().id;
        expect(orders.byId(id)!.canCancel, isTrue);
        final at = DateTime(2025, 9, 18, 10, 15);
        final c = await orders.cancelOrder(
          id,
          reason: 'Found a better price',
          note: '  cheaper elsewhere ',
          now: at,
        );
        expect(c!.status, OrderStatus.cancelled);
        expect(c.cancelReason, 'Found a better price');
        expect(c.cancelNote, 'cheaper elsewhere');
        expect(c.cancelledAt, at);
        expect(c.refundStatus, 'Refund Initiated');
        // Duplicate cancellation is refused and changes nothing.
        expect(await orders.cancelOrder(id, reason: 'Other reason'), isNull);
        expect(orders.byId(id)!.cancelReason, 'Found a better price');

        // Persisted: a fresh provider sees the cancelled seed order.
        final reloaded = OrderProvider();
        await reloaded.load();
        expect(reloaded.byId(id)!.status, OrderStatus.cancelled);
        expect(reloaded.byId(id)!.cancelReason, 'Found a better price');
      },
    );

    test(
      'out-for-delivery cannot be cancelled; unpaid has no refund',
      () async {
        final orders = OrderProvider();
        expect(
          await orders.cancelOrder('NEX202409230125', reason: 'x'),
          isNull,
        );
        final failed = await failedOrder(orders);
        final c = await orders.cancelOrder(failed.id, reason: 'Payment issues');
        expect(c!.refundStatus, isNull);
        expect(refundInfoFor(c).$1, 'No Refund Needed');
        expect(refundInfoFor(crewOrder()).$1, 'Refund Information');
      },
    );
  });

  group('OrderProvider — payment retry', () {
    test(
      'failure stays failed; success marks paid; no double payment',
      () async {
        final orders = OrderProvider();
        final order = await failedOrder(orders);
        expect(order.paymentFailed, isTrue);
        final upi = kPaymentMethods.firstWhere((m) => m.id == 'upi');

        PaymentService.failNextPayment.value = true;
        final r1 = await orders.retryPayment(order.id, method: upi);
        expect(r1.success, isFalse);
        expect(orders.byId(order.id)!.paymentStatus, PaymentStatus.failed);
        expect(PaymentService.failNextPayment.value, isFalse); // one-shot

        final net = kPaymentMethods.firstWhere((m) => m.id == 'netbanking');
        final r2 = await orders.retryPayment(order.id, method: net);
        expect(r2.success, isTrue);
        expect(orders.byId(order.id)!.isPaid, isTrue);
        expect(orders.byId(order.id)!.paymentLabel, 'Net Banking');

        final r3 = await orders.retryPayment(order.id, method: upi);
        expect(r3.success, isFalse);
        expect(r3.failureReason, 'This order is already paid.');
      },
    );

    test('concurrent retries are blocked', () async {
      PaymentService.delay = const Duration(milliseconds: 20);
      final orders = OrderProvider();
      final order = await failedOrder(orders);
      final upi = kPaymentMethods.first;
      final first = orders.retryPayment(order.id, method: upi);
      final second = await orders.retryPayment(order.id, method: upi);
      expect(second.failureReason, 'A payment is already in progress.');
      expect((await first).success, isTrue);
    });
  });

  group('Screens', () {
    late GlobalKey<NavigatorState> navKey;
    late OrderProvider orders;
    late ExchangeReturnProvider er;
    late WishlistProvider wishlist;
    late SellerProvider seller;

    Future<void> pump(WidgetTester tester, String route, [Object? args]) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      final original = FlutterError.onError;
      FlutterError.onError = (d) {
        // Ahem-font overflow is a test-only artifact (see phase3_test).
        if (d.exceptionAsString().contains('overflowed')) return;
        original?.call(d);
      };
      addTearDown(() => FlutterError.onError = original);
      navKey = GlobalKey<NavigatorState>();
      orders = OrderProvider();
      er = ExchangeReturnProvider();
      wishlist = WishlistProvider();
      seller = SellerProvider();
      await tester.runAsync(wishlist.load);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ProductProvider()),
            ChangeNotifierProvider.value(value: wishlist),
            ChangeNotifierProvider(create: (_) => AuthProvider(signedIn: true)),
            ChangeNotifierProvider(create: (_) => ProfileProvider()),
            ChangeNotifierProvider(create: (_) => WalletProvider()),
            ChangeNotifierProvider(create: (_) => CouponProvider()),
            ChangeNotifierProvider(create: (_) => NotificationProvider()),
            ChangeNotifierProvider(create: (_) => CartProvider()),
            ChangeNotifierProvider(create: (_) => CheckoutProvider()),
            ChangeNotifierProvider(create: (_) => ReviewProvider()),
            ChangeNotifierProvider.value(value: orders),
            ChangeNotifierProvider.value(value: er),
            ChangeNotifierProvider.value(value: seller),
          ],
          child: MaterialApp(
            navigatorKey: navKey,
            theme: AppTheme.light,
            initialRoute: AppRoutes.shop,
            onGenerateRoute: AppRouter.onGenerateRoute,
          ),
        ),
      );
      await tester.pumpAndSettle();
      navKey.currentState!.pushNamed(route, arguments: args);
      await tester.pumpAndSettle();
    }

    Future<void> reveal(WidgetTester tester, Finder f) async {
      if (f.evaluate().isNotEmpty) return;
      final list = find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first;
      await tester.scrollUntilVisible(f, 250, scrollable: list);
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, Finder f) async {
      await reveal(tester, f);
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    testWidgets('Order Details → Cancel Order → confirm → Order Cancelled', (
      tester,
    ) async {
      final id = crewOrder().id;
      await pump(tester, AppRoutes.orderDetails, id);
      await tap(tester, find.text('Cancel Order'));
      expect(find.text('Why are you cancelling?'), findsOneWidget);

      // No reason → validation, nothing cancelled.
      await tap(tester, find.widgetWithText(ElevatedButton, 'Cancel Order'));
      expect(find.text('Please select a reason'), findsWidgets);
      expect(orders.byId(id)!.status, OrderStatus.confirmed);

      await tap(tester, find.text('Found a better price'));
      await tester.enterText(find.byType(TextField), 'Saw it cheaper');
      await tester.pumpAndSettle();
      expect(find.text('14/200'), findsOneWidget);

      // Dialog → Keep Order leaves the order untouched.
      await tap(tester, find.widgetWithText(ElevatedButton, 'Cancel Order'));
      expect(
        find.text('Are you sure you want to cancel this order?'),
        findsOneWidget,
      );
      await tap(tester, find.widgetWithText(TextButton, 'Keep Order'));
      expect(orders.byId(id)!.status, OrderStatus.confirmed);

      await tap(tester, find.widgetWithText(ElevatedButton, 'Cancel Order'));
      await tap(tester, find.text('Yes, Cancel Order'));
      expect(find.text('Order Cancelled'), findsOneWidget);
      await reveal(tester, find.textContaining('“Found a better price”'));
      expect(find.textContaining('“Found a better price”'), findsOneWidget);
      expect(orders.byId(id)!.status, OrderStatus.cancelled);
      expect(orders.byId(id)!.cancelNote, 'Saw it cheaper');

      await tap(tester, find.text('View Orders'));
      expect(find.text('My Orders'), findsOneWidget);
    });

    testWidgets('Cancellation Successful: Save for Later adds to wishlist', (
      tester,
    ) async {
      final id = crewOrder().id;
      await pump(tester, AppRoutes.orderDetails, id);
      await tester.runAsync(
        () => orders.cancelOrder(id, reason: 'Changed my mind'),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text('View Cancellation Details'));
      expect(find.text('Cancellation Successful'), findsOneWidget);
      await reveal(tester, find.text('Reason: Changed my mind'));
      expect(find.text('Reason: Changed my mind'), findsOneWidget);
      expect(wishlist.contains('p_tee_solid_crew'), isFalse);
      await tap(tester, find.text('Save for Later'));
      expect(wishlist.contains('p_tee_solid_crew'), isTrue);
      expect(find.text('Saved for Later'), findsOneWidget);
    });

    testWidgets('Return Request: validation, submit, duplicate blocked', (
      tester,
    ) async {
      final order = recentDelivered;
      final item = order.items.first;
      await pump(tester, AppRoutes.orderDetails, order.id);
      await tap(tester, find.text('Exchange / Return'));
      await tap(tester, find.text('Return ${item.name}'));
      expect(find.text('Return Request'), findsOneWidget);
      expect(find.text('Eligible for Return'), findsOneWidget);

      await tap(tester, find.text('Submit Return Request'));
      expect(find.text('Please select a reason'), findsWidgets);

      await tap(tester, find.text('Other reason'));
      await tap(tester, find.text('Submit Return Request'));
      expect(find.text('Please tell us the reason'), findsWidgets);

      await tester.enterText(find.byType(TextField), 'Colour looks different');
      await tester.pumpAndSettle();
      await tap(tester, find.text('Submit Return Request'));
      expect(
        find.text('Return / Exchange\nRequest Submitted!'),
        findsOneWidget,
      );
      final requests = er.requestsForOrder(order.id);
      expect(requests, hasLength(1));
      expect(requests.first.details, 'Colour looks different');

      // The same line can no longer be returned.
      expect(er.isItemEligible(order, item), isFalse);
    });

    testWidgets('Payment Failed: retry fails, then succeeds', (tester) async {
      await pump(tester, AppRoutes.shop);
      final order = await tester.runAsync(() => failedOrder(orders));
      navKey.currentState!.pushNamed(
        AppRoutes.paymentFailed,
        arguments: order!.id,
      );
      await tester.pumpAndSettle();
      expect(find.text('Payment Failed'), findsOneWidget);
      expect(find.text('#${order.id}'), findsOneWidget);

      PaymentService.failNextPayment.value = true;
      await tap(tester, find.text('Try Again'));
      expect(
        find.text('Payment failed again. No amount was charged.'),
        findsOneWidget,
      );
      expect(orders.byId(order.id)!.paymentFailed, isTrue);

      await tap(tester, find.text('Check with Your Bank'));
      expect(find.text('Money debited?'), findsOneWidget);
      await tap(tester, find.text('Got it'));

      await tap(tester, find.text('Choose a Different Payment Method'));
      await tap(tester, find.text('Net Banking'));
      expect(find.text('Order Placed Successfully!'), findsOneWidget);
      expect(orders.byId(order.id)!.isPaid, isTrue);
      expect(orders.byId(order.id)!.paymentLabel, 'Net Banking');
    });

    testWidgets('Checkout: a failed demo payment opens Payment Failed', (
      tester,
    ) async {
      await pump(tester, AppRoutes.shop);
      final ctx = navKey.currentContext!;
      final cart = ctx.read<CartProvider>()..loadTestFixture();
      ctx.read<CheckoutProvider>()
        ..startFromCart(cart)
        ..selectPayment('card');
      PaymentService.failNextPayment.value = true;
      navKey.currentState!.pushNamed(AppRoutes.checkoutReview);
      await tester.pumpAndSettle();
      await tap(tester, find.textContaining('Place Order & Pay'));
      expect(find.text('Payment Failed'), findsOneWidget);
      final placed = orders.orders.first;
      expect(placed.paymentFailed, isTrue);
      expect(placed.paymentLabel, 'Credit Card');
    });

    testWidgets('Product → Sold by → Seller Details → follow → policy', (
      tester,
    ) async {
      await pump(
        tester,
        AppRoutes.productDetails,
        productById('p_tee_solid_crew'),
      );
      await tap(tester, find.text('Nexstylo Retail'));
      expect(find.text('Seller Details'), findsOneWidget);
      await tap(tester, find.text('Follow'));
      expect(find.text('Following'), findsOneWidget);
      expect(seller.following, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('nexstylo_seller_following_v1'), isTrue);

      await tap(tester, find.text('Shipping Policy'));
      expect(find.text('Delivery charges'), findsOneWidget);
      await tap(tester, find.text('Return Policy'));
      expect(find.text('Return window'), findsOneWidget);
    });
  });
}
