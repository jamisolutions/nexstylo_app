import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nexstylo/providers/auth_provider.dart';
import 'package:nexstylo/providers/coupon_provider.dart';
import 'package:nexstylo/providers/notification_provider.dart';
import 'package:nexstylo/providers/profile_provider.dart';
import 'package:nexstylo/providers/wallet_provider.dart';
import 'package:nexstylo/core/routes/app_router.dart';
import 'package:nexstylo/core/routes/app_routes.dart';
import 'package:nexstylo/core/theme/app_theme.dart';
import 'package:nexstylo/data/mock_addresses.dart';
import 'package:nexstylo/data/mock_orders.dart';
import 'package:nexstylo/data/mock_tracking_data.dart';
import 'package:nexstylo/models/checkout_model.dart';
import 'package:nexstylo/models/order_model.dart';
import 'package:nexstylo/models/request_status_model.dart';
import 'package:nexstylo/models/tracking_model.dart';
import 'package:nexstylo/providers/cart_provider.dart';
import 'package:nexstylo/providers/checkout_provider.dart';
import 'package:nexstylo/providers/exchange_return_provider.dart';
import 'package:nexstylo/providers/order_provider.dart';
import 'package:nexstylo/providers/product_provider.dart';
import 'package:nexstylo/providers/wishlist_provider.dart';
import 'package:nexstylo/widgets/exchanges_returns/photo_attachment_picker.dart';

/// The seed order delivered 2 days ago (inside the 7-day window).
Order get recentOrder => kMockOrders.first;

Order customOrder({
  int qty = 2,
  int couponP = 0,
  DateTime? deliveredAt,
  OrderStatus status = OrderStatus.delivered,
}) {
  final base = recentOrder.items.first;
  final item = OrderItem(
    productId: base.productId,
    name: base.name,
    subtitle: base.subtitle,
    image: base.image,
    color: base.color,
    size: base.size,
    quantity: qty,
    priceP: base.priceP,
    mrpP: base.mrpP,
  );
  final other = recentOrder.items[1];
  final subtotal = item.priceP * qty + other.priceP;
  return Order(
    id: 'NEXTEST0001',
    placedAt: DateTime.now().subtract(const Duration(days: 3)),
    status: status,
    items: [item, other],
    address: kMockAddresses.first,
    paymentLabel: 'UPI (GPay)',
    price: PriceBreakdown(
      itemCount: qty + 1,
      totalMrpP: item.mrpP * qty + other.mrpP,
      subtotalP: subtotal,
      productDiscountP: 0,
      couponDiscountP: couponP,
      shippingP: 0,
      totalPayableP: subtotal - couponP,
    ),
    deliveredAt:
        deliveredAt ?? DateTime.now().subtract(const Duration(days: 1)),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ExchangeReturnProvider.submitDelay = Duration.zero;
  });

  group('Eligibility', () {
    test('recently delivered order is eligible', () {
      final er = ExchangeReturnProvider();
      expect(recentOrder.status, OrderStatus.delivered);
      expect(er.orderEligibility(recentOrder), Eligibility.eligible);
    });

    test('undelivered and expired orders are not eligible', () {
      final er = ExchangeReturnProvider();
      final ofd = kMockOrders.firstWhere((o) => o.id == 'NEX202409230125');
      expect(er.orderEligibility(ofd), Eligibility.notDelivered);
      final old = kMockOrders.firstWhere((o) => o.id == 'NEX202409010890');
      expect(er.orderEligibility(old), Eligibility.windowClosed);
    });

    test('window boundary is configurable 7 days', () {
      final delivered = DateTime(2025, 1, 1, 12);
      expect(
        ReturnPolicy.isWithinWindow(delivered, DateTime(2025, 1, 8, 12)),
        isTrue,
      );
      expect(
        ReturnPolicy.isWithinWindow(delivered, DateTime(2025, 1, 8, 13)),
        isFalse,
      );
    });
  });

  group('Draft & submission', () {
    test(
      'full exchange submission creates a request and resets draft',
      () async {
        final er = ExchangeReturnProvider();
        final order = recentOrder;
        final item = order.items.first;
        er.startDraft(order);
        er.toggleItem(order, item);
        er.setType(RequestType.exchange);
        expect(er.validateSelection(order), contains('exchange size'));
        er.setReplacementSize(item.lineKey, 'L');
        expect(er.validateSelection(order), isNull);
        expect(er.validateReasons(order), isNotNull);
        er.setReason(item.lineKey, ReturnReason.sizeTooSmall);
        expect(er.validateAll(order), isNull);

        final before = er.requests.length;
        final req = await er.submit(order);
        expect(req.id, startsWith('NEXR'));
        expect(req.orderId, order.id);
        expect(req.status, RequestStatus.submitted);
        expect(req.items.single.replacement!.size, 'L');
        expect(req.pickupAddress.id, order.address.id);
        expect(er.requests.length, before + 1);
        expect(er.requests.first.id, req.id); // newest first
        expect(er.draft, isNull);

        // Same line can no longer be requested.
        expect(er.remainingQuantity(order, item), 0);
        er.startDraft(order);
        er.toggleItem(order, item);
        expect(er.draft!.isSelected(item.lineKey), isFalse);
      },
    );

    test('"Other reason" requires an explanation', () {
      final er = ExchangeReturnProvider();
      final order = recentOrder;
      final item = order.items[1];
      er.startDraft(order);
      er.toggleItem(order, item);
      er.setType(RequestType.returnItem);
      er.setReason(item.lineKey, ReturnReason.other);
      expect(er.validateDetails(), isNotNull);
      er.setDetails('Stitching issue');
      expect(er.validateDetails(), isNull);
    });

    test('details are capped at 250 characters', () {
      final er = ExchangeReturnProvider()..startDraft(recentOrder);
      er.setDetails('x' * 400);
      expect(er.draft!.details.length, 250);
    });

    test('quantity cannot exceed what was purchased', () {
      final er = ExchangeReturnProvider();
      final order = customOrder(qty: 2);
      final item = order.items.first;
      er.startDraft(order);
      er.toggleItem(order, item);
      er.setItemQuantity(order, item, 5);
      expect(er.draft!.quantities[item.lineKey], 2);
      er.setItemQuantity(order, item, 0);
      expect(er.draft!.quantities[item.lineKey], 1);
    });

    test('duplicate submission is rejected while one is running', () async {
      ExchangeReturnProvider.submitDelay = const Duration(milliseconds: 30);
      final er = ExchangeReturnProvider();
      final order = recentOrder;
      final item = order.items[2];
      er
        ..startDraft(order)
        ..toggleItem(order, item)
        ..setType(RequestType.returnItem)
        ..setReason(item.lineKey, ReturnReason.damaged);
      final first = er.submit(order);
      await expectLater(er.submit(order), throwsStateError);
      final req = await first;
      expect(er.requests.where((r) => r.id == req.id).length, 1);
    });

    test('submitted requests persist across reloads', () async {
      final er = ExchangeReturnProvider();
      final order = recentOrder;
      final item = order.items.first;
      er
        ..startDraft(order)
        ..toggleItem(order, item)
        ..setType(RequestType.returnItem)
        ..setReason(item.lineKey, ReturnReason.changedMind);
      final req = await er.submit(order);

      final reloaded = ExchangeReturnProvider();
      await reloaded.load();
      expect(reloaded.byId(req.id), isNotNull);
      expect(reloaded.byId(req.id)!.type, RequestType.returnItem);
    });
  });

  group('Refund simulation', () {
    test('refund uses price paid minus coupon share, never MRP', () {
      final order = customOrder(qty: 2, couponP: 30000);
      final item = order.items.first;
      final refund = ExchangeReturnProvider.allocateRefundP(order, {
        item.lineKey: 2,
      });
      final paid = item.priceP * 2;
      expect(refund, lessThan(paid));
      expect(refund, greaterThan(0));
      expect(refund, lessThan(item.mrpP * 2));
      final share = (30000 * paid / order.price.subtotalP).round();
      expect(refund, paid - share);
    });

    test('refund for all items never exceeds amount paid', () {
      final order = customOrder(qty: 2, couponP: 50000);
      final all = {for (final i in order.items) i.lineKey: i.quantity};
      expect(
        ExchangeReturnProvider.allocateRefundP(order, all),
        lessThanOrEqualTo(order.price.totalPayableP),
      );
    });

    test(
      'simulated lifecycle ends in a refund of the allocated amount',
      () async {
        final er = ExchangeReturnProvider();
        final order = recentOrder;
        final item = order.items[1];
        er
          ..startDraft(order)
          ..toggleItem(order, item)
          ..setType(RequestType.returnItem)
          ..setReason(item.lineKey, ReturnReason.qualityIssue);
        final req = await er.submit(order);
        for (var i = 0; i < 4; i++) {
          await er.simulateNextStatus(req.id);
        }
        final done = er.byId(req.id)!;
        expect(done.status, RequestStatus.refunded);
        expect(done.refund!.amountP, req.refundableP);
        expect(done.refund!.amountP, item.priceP);
      },
    );
  });

  group('History & tracking', () {
    test('filters count exchanges and returns', () {
      final er = ExchangeReturnProvider();
      expect(er.countFor(RequestFilter.all), 4);
      expect(er.countFor(RequestFilter.exchange), 1);
      expect(er.countFor(RequestFilter.returns), 3);
      er.setFilter(RequestFilter.exchange);
      expect(er.visibleRequests.every((r) => r.isExchange), isTrue);
    });

    test('tracking reflects status without advancing it', () {
      final ofd = kMockOrders.firstWhere((o) => o.id == 'NEX202409230125');
      final t = mockTrackingFor(ofd);
      expect(t.currentStage, TrackingStage.outForDelivery);
      expect(t.isCompleted(TrackingStage.delivered), isFalse);
      final delivered = mockTrackingFor(recentOrder);
      expect(delivered.isCompleted(TrackingStage.delivered), isTrue);
    });

    test('address edits only allowed before shipping', () async {
      final orders = OrderProvider();
      final ofd = orders.byId('NEX202409230125')!;
      expect(
        await orders.updateOrderAddress(ofd.id, kMockAddresses[1]),
        isFalse,
      );
    });
  });

  group('Photo validation', () {
    test('accepts JPG/PNG up to 5 MB only', () {
      expect(PhotoValidator.validate('a.jpg', 1000), isNull);
      expect(PhotoValidator.validate('a.PNG', 5 * 1024 * 1024), isNull);
      expect(PhotoValidator.validate('a.gif', 1000), isNotNull);
      expect(PhotoValidator.validate('a.jpeg', 6 * 1024 * 1024), isNotNull);
    });

    test('max five photos per request', () {
      final er = ExchangeReturnProvider()..startDraft(recentOrder);
      final added = er.addPhotos(List.generate(7, (i) => '/tmp/p$i.jpg'));
      expect(added, 5);
      er.removePhoto('/tmp/p0.jpg');
      expect(er.draft!.photos.length, 4);
    });
  });

  // ---- Widget render + flow tests ----------------------------------------

  late GlobalKey<NavigatorState> navKey;
  late ExchangeReturnProvider er;

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // Same as flow_test.dart: overflow under the wide Ahem test font is a
    // test-only artifact; build / navigation errors still fail.
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('overflowed')) return;
      originalOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalOnError);

    navKey = GlobalKey<NavigatorState>();
    er = ExchangeReturnProvider();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ProductProvider()),
          ChangeNotifierProvider(create: (_) => WishlistProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider(signedIn: true)),
          ChangeNotifierProvider(create: (_) => ProfileProvider()),
          ChangeNotifierProvider(create: (_) => WalletProvider()),
          ChangeNotifierProvider(create: (_) => CouponProvider()),
          ChangeNotifierProvider(create: (_) => NotificationProvider()),
          ChangeNotifierProvider(create: (_) => CartProvider()),
          ChangeNotifierProvider(create: (_) => CheckoutProvider()),
          ChangeNotifierProvider(create: (_) => OrderProvider()),
          ChangeNotifierProvider.value(value: er),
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
  }

  Future<void> push(WidgetTester tester, String route, [Object? arg]) async {
    navKey.currentState!.pushNamed(route, arguments: arg);
    await tester.pumpAndSettle();
  }

  testWidgets('Order Details and Track Order render', (tester) async {
    await pumpApp(tester);
    await push(tester, AppRoutes.orderDetails, 'NEX202409230125');
    expect(find.text('Order Details'), findsOneWidget);
    expect(find.text('Out for Delivery'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Order Items (4)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Order Items (4)'), findsOneWidget);

    await push(tester, AppRoutes.trackOrder, 'NEX202409230125');
    expect(find.text('Track Order'), findsOneWidget);
    expect(find.text('BLR1234567890'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget); // Delivered stage
  });

  testWidgets('completion, status and history screens render', (tester) async {
    await pumpApp(tester);
    await push(tester, AppRoutes.myExchangesReturns);
    expect(find.text('My Exchanges & Returns'), findsOneWidget);
    expect(find.text('All (4)'), findsOneWidget);
    expect(find.text('Exchange Completed'), findsOneWidget);

    await tester.tap(find.text('Return (3)'));
    await tester.pumpAndSettle();
    expect(find.text('Exchange Completed'), findsNothing);

    await push(tester, AppRoutes.exchangeStatus, 'NEXR202409101112');
    expect(find.text('Your item is under review'), findsOneWidget);

    await push(tester, AppRoutes.exchangeCompleted, 'NEXR202409230125');
    expect(find.text('Exchange Completed!'), findsOneWidget);

    await push(tester, AppRoutes.returnRefunded, 'NEXR202409150678');
    expect(find.text('Return Refunded!'), findsOneWidget);
    expect(find.text('₹2,199'), findsWidgets);

    // A request that is not refunded never shows the refunded screen.
    await push(tester, AppRoutes.returnRefunded, 'NEXR202409101112');
    expect(find.text('Return Refunded!'), findsNothing);
    expect(find.text('This return is still in progress'), findsOneWidget);
  });

  testWidgets('end-to-end exchange flow through all four steps', (
    tester,
  ) async {
    await pumpApp(tester);
    final order = recentOrder;
    er.startDraft(order);
    await push(tester, AppRoutes.exchangeSelect, order.id);
    expect(find.text('Select Item(s)'), findsOneWidget);

    // Continue without selection is blocked.
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Select at least one item'), findsOneWidget);
    expect(find.text('Select Item(s)'), findsOneWidget);

    await tester.tap(find.text('Linen Shirt'));
    await tester.pumpAndSettle();
    expect(find.text('1 item selected'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('L'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('L'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('L'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 2 — reason.
    expect(find.text('Why do you want to return or exchange?'), findsOneWidget);
    await tester.ensureVisible(find.text('Size too small'));
    await tester.tap(find.text('Size too small'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 3 — details.
    expect(find.text('Additional Details'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Too tight on shoulders');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 4 — review, then Edit returns to Reason with data intact.
    expect(find.text('Request Summary'), findsOneWidget);
    expect(find.text('Too tight on shoulders'), findsOneWidget);
    await tester.tap(find.text('Edit').at(1)); // Reason row
    await tester.pumpAndSettle();
    expect(er.draft!.reasons.values.single, ReturnReason.sizeTooSmall);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Submit Request'));
    await tester.pumpAndSettle();
    expect(find.text('Return / Exchange\nRequest Submitted!'), findsOneWidget);
    expect(er.draft, isNull);
    final created = er.requests.first;
    expect(find.text('#${created.id}'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('View Exchange/Return Status'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('View Exchange/Return Status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View Exchange/Return Status'));
    await tester.pumpAndSettle();
    expect(find.text('Exchange / Return Status'), findsOneWidget);
    // Opening the status screen does not advance the request.
    expect(er.byId(created.id)!.status, RequestStatus.submitted);

    // Back navigation never re-enters the submitted draft steps.
    navKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('Submit Request'), findsNothing);
    expect(find.text('Select Item(s)'), findsNothing);
  });
}
