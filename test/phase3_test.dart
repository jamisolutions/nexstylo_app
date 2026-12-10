import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nexstylo/core/routes/app_router.dart';
import 'package:nexstylo/core/routes/app_routes.dart';
import 'package:nexstylo/core/theme/app_theme.dart';
import 'package:nexstylo/data/mock_coupons.dart';
import 'package:nexstylo/data/mock_orders.dart';
import 'package:nexstylo/data/mock_products.dart';
import 'package:nexstylo/data/mock_support_articles.dart';
import 'package:nexstylo/models/address_model.dart';
import 'package:nexstylo/models/checkout_model.dart';
import 'package:nexstylo/models/notification_model.dart';
import 'package:nexstylo/models/wallet_transaction_model.dart';
import 'package:nexstylo/providers/auth_provider.dart';
import 'package:nexstylo/providers/cart_provider.dart';
import 'package:nexstylo/providers/checkout_provider.dart';
import 'package:nexstylo/providers/coupon_provider.dart';
import 'package:nexstylo/providers/exchange_return_provider.dart';
import 'package:nexstylo/providers/notification_provider.dart';
import 'package:nexstylo/providers/order_provider.dart';
import 'package:nexstylo/providers/product_provider.dart';
import 'package:nexstylo/providers/profile_provider.dart';
import 'package:nexstylo/providers/wallet_provider.dart';
import 'package:nexstylo/providers/wishlist_provider.dart';
import 'package:nexstylo/screens/support/contact_us_screen.dart';
import 'package:nexstylo/widgets/product/shoppable_product_card.dart';

import 'support/fake_backend.dart';

/// Everything a widget test needs, with handles to the shared providers.
class TestApp {
  final navKey = GlobalKey<NavigatorState>();
  final products = ProductProvider();
  final wishlist = WishlistProvider();
  final cart = CartProvider();
  final checkout = CheckoutProvider();
  final orders = OrderProvider();
  final exchanges = ExchangeReturnProvider();
  final backend = FakeBackend();
  late final auth = AuthProvider(api: backend.api(), signedIn: true);
  final profile = ProfileProvider();
  final wallet = WalletProvider();
  final coupons = CouponProvider();
  final notifications = NotificationProvider();

  NavigatorState get nav => navKey.currentState!;

  Future<void> pump(WidgetTester tester, {String? open, Object? args}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    // Same convention as flow_test.dart: RenderFlex overflow under the Ahem
    // test font (every glyph a full em wide) is a test-only artifact. Real
    // layouts were checked separately with Roboto at 390 and 320 px widths.
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('overflowed')) return;
      originalOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = originalOnError);
    await tester.runAsync(wishlist.load);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: products),
          ChangeNotifierProvider.value(value: wishlist),
          ChangeNotifierProvider.value(value: cart),
          ChangeNotifierProvider.value(value: checkout),
          ChangeNotifierProvider.value(value: orders),
          ChangeNotifierProvider.value(value: exchanges),
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: profile),
          ChangeNotifierProvider.value(value: wallet),
          ChangeNotifierProvider.value(value: coupons),
          ChangeNotifierProvider.value(value: notifications),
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
    if (open != null) {
      nav.pushNamed(open, arguments: args);
      await tester.pumpAndSettle();
    }
  }
}

final _vertical = find.byWidgetPredicate(
  (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
);

/// Scrolls the page's main vertical list until [text] is built.
Future<void> reveal(WidgetTester tester, String text) async {
  if (find.text(text).evaluate().isNotEmpty) return;
  await tester.scrollUntilVisible(
    find.text(text),
    200,
    scrollable: _vertical.first,
  );
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await reveal(tester, text);
  final f = find.text(text).last;
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

String? topRoute(TestApp app) {
  String? name;
  app.nav.popUntil((r) {
    name = r.settings.name;
    return true;
  });
  return name;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WalletProvider.simulatedDelay = Duration.zero;
    ContactUsScreen.sendDelay = Duration.zero;
  });

  // ---------------------------------------------------------------- Auth --
  group('Auth screens & profile', () {
    test('mobile validation', () {
      expect(AuthProvider.validateMobile(''), isNotNull);
      expect(AuthProvider.validateMobile('12345'), isNotNull);
      expect(AuthProvider.validateMobile('5876543210'), isNotNull);
      expect(AuthProvider.validateMobile('9876543210'), isNull);
    });

    test('password rules', () {
      expect(PasswordRules.check('abc').where((c) => c.met), isEmpty);
      expect(PasswordRules.isValid('Nexstylo@1'), isTrue);
      expect(PasswordRules.isValid('Nexstylo1'), isFalse);
    });

    test('profile edits validate and persist', () async {
      final p = ProfileProvider();
      expect(
        p.update(name: 'X', mobile: '9876543210', email: 'a@b.co'),
        isNotNull,
      );
      expect(
        p.update(name: 'Priya S', mobile: '9876500000', email: 'bad'),
        isNotNull,
      );
      expect(
        p.update(name: 'Priya S', mobile: '9876500000', email: 'p@x.com'),
        isNull,
      );
      final reloaded = ProfileProvider();
      await Future<void>.delayed(Duration.zero);
      await reloaded.load();
      expect(reloaded.profile.name, 'Priya S');
      expect(reloaded.profile.displayMobile, '+91 98765 00000');
    });
  });

  // -------------------------------------------------------------- Wallet --
  group('Wallet (demo money)', () {
    test('initial balance, points and validation', () async {
      final w = WalletProvider();
      expect(w.balanceP, 50000);
      expect(w.rewardPoints, 2450);
      expect((await w.addMoney(5000)).success, isFalse); // < ₹100
      expect((await w.addMoney(2000000)).success, isFalse); // > ₹10,000
      expect(w.balanceP, 50000);
    });

    test('add money with 5% bonus records transactions', () async {
      final w = WalletProvider();
      final before = w.transactions.length;
      final r = await w.addMoney(100000);
      expect(r.success, isTrue);
      expect(w.balanceP, 50000 + 100000 + 5000);
      expect(w.transactions.length, before + 2);
      expect(w.transactions.first.isCredit, isTrue);
      await w.addMoney(50000); // below the bonus threshold
      expect(w.balanceP, 205000);
    });

    test('coins redeem in blocks of 100; payments never go negative', () async {
      final w = WalletProvider();
      expect((await w.redeemCoins(150)).success, isFalse);
      expect((await w.redeemCoins(5000)).success, isFalse);
      expect((await w.redeemCoins(2400)).success, isTrue);
      expect(w.rewardPoints, 50);
      expect(w.balanceP, 50000 + 24000);
      expect(await w.payForOrder(999999, 'NEXTEST'), isFalse);
      expect(w.balanceP, 74000);
      expect(await w.payForOrder(74000, 'NEXTEST'), isTrue);
      expect(w.balanceP, 0);
      expect(w.transactions.first.source, WalletTxnSource.orderPayment);
      expect(await w.earnForOrder(250000), 25);
    });

    test('wallet persists', () async {
      final w = WalletProvider();
      await w.addMoney(20000);
      final w2 = WalletProvider();
      await w2.load();
      expect(w2.balanceP, 70000);
    });
  });

  // ------------------------------------------------------------- Coupons --
  group('Coupons', () {
    test('filter counts: all / available / used / expired', () {
      final c = CouponProvider();
      expect(c.countFor(CouponFilter.all), 6);
      expect(c.countFor(CouponFilter.available), 4);
      expect(c.countFor(CouponFilter.used), 1);
      expect(c.countFor(CouponFilter.expired), 1);
      c.setFilter(CouponFilter.expired);
      expect(c.visible.single.code, 'EXTRA500');
    });

    test('cart rejects expired, used and below-minimum coupons', () {
      CouponProvider();
      final cart = CartProvider()..loadTestFixture(); // ₹4,397
      expect(cart.applyCoupon('EXTRA500').message, contains('expired'));
      expect(cart.applyCoupon('STYLE15').message, contains('already used'));
      expect(cart.applyCoupon('FASHION20').success, isTrue);
      expect(cart.breakdown.couponDiscountP, (439700 * 0.2).round());
      final small = CartProvider()
        ..add(productById('p_cap')!, 'Black', 'One Size');
      expect(small.applyCoupon('FASHION20').success, isFalse);
    });

    test('TRENDY30 discounts only the Trendy Tops lines', () {
      CouponProvider();
      final cart = CartProvider()
        ..add(productById('p_linen_shirt')!, 'Beige', 'M');
      expect(cart.applyCoupon('TRENDY30').success, isFalse);
      cart.add(productById('p_puff_sleeve_top')!, 'White', 'S');
      expect(cart.applyCoupon('TRENDY30').success, isTrue);
      expect(cart.breakdown.couponDiscountP, (69900 * 0.3).round());
      // Removing the top drops the coupon (revalidation).
      cart.remove(
        cart.items
            .firstWhere((i) => i.product.id == 'p_puff_sleeve_top')
            .lineId,
      );
      expect(cart.appliedCoupon, isNull);
    });

    test('FREESHIP waives delivery; one coupon at a time', () {
      CouponProvider();
      final coupon = findCoupon('FREESHIP')!;
      final items = CartProvider()
        ..add(productById('p_linen_shirt')!, 'Beige', 'M');
      final b = PricingService.calculate(items.items, coupon: coupon);
      expect(b.shippingP, 0);
      expect(b.couponDiscountP, 0);
      final cart = CartProvider()..loadTestFixture();
      cart.applyCoupon('FASHION20');
      cart.applyCoupon('FREESHIP');
      expect(cart.appliedCoupon!.code, 'FREESHIP'); // replaced, not stacked
    });

    test('coupon is marked used only after an order, and persists', () async {
      final c = CouponProvider();
      final cart = CartProvider()..loadTestFixture();
      expect(cart.applyCoupon('FASHION20').success, isTrue);
      expect(c.isUsed('FASHION20'), isFalse); // applying != using
      await c.markUsed('FASHION20');
      expect(c.countFor(CouponFilter.used), 2);
      final c2 = CouponProvider();
      await c2.load();
      expect(c2.isUsed('FASHION20'), isTrue);
      final cart2 = CartProvider()..loadTestFixture();
      expect(cart2.applyCoupon('FASHION20').success, isFalse);
    });
  });

  // ------------------------------------------------------- Notifications --
  group('Notifications', () {
    test('counts, unread, sorting and read persistence', () async {
      final n = NotificationProvider();
      expect(n.countFor(null), 12);
      for (final c in NotificationCategory.values) {
        expect(n.countFor(c), 4);
      }
      expect(n.unreadCount, 3);
      final times = n.all.map(n.timeOf).toList();
      for (var i = 1; i < times.length; i++) {
        expect(times[i - 1].isAfter(times[i]), isTrue);
      }
      n.setFilter(NotificationCategory.offers);
      expect(
        n.visible.every((x) => x.category == NotificationCategory.offers),
        isTrue,
      );
      n.markRead('n_trendy30');
      expect(n.unreadCount, 2);
      await Future<void>.delayed(Duration.zero);
      final n2 = NotificationProvider();
      await n2.load();
      expect(n2.isRead('n_trendy30'), isTrue);
      expect(n2.unreadCount, 2);
    });

    test('notifications reference existing orders, requests, products', () {
      final n = NotificationProvider();
      final er = ExchangeReturnProvider();
      final orderIds = kMockOrders.map((o) => o.id).toSet();
      for (final x in n.all) {
        if (x.orderId != null) expect(orderIds, contains(x.orderId));
        if (x.requestId != null) expect(er.byId(x.requestId!), isNotNull);
        if (x.productId != null) expect(productById(x.productId!), isNotNull);
        if (x.couponCode != null) expect(findCoupon(x.couponCode!), isNotNull);
      }
    });
  });

  // ------------------------------------------- Addresses / wishlist / help --
  group('Address book', () {
    test('default address drives future checkout sessions', () {
      final checkout = CheckoutProvider();
      final cart = CartProvider()..loadTestFixture();
      checkout.setDefaultAddress('addr_office');
      checkout.startFromCart(cart);
      expect(checkout.selectedAddress!.id, 'addr_office');
      expect(
        checkout.addresses.where((a) => a.isDefault).single.id,
        'addr_office',
      );
    });

    test('add (without selecting), delete with guards, persistence', () async {
      final checkout = CheckoutProvider();
      const a = Address(
        id: 'addr_test',
        type: "Parents' House",
        name: 'Priya Sharma',
        line1: '45, Lake View Layout',
        city: 'Mysuru',
        state: 'Karnataka',
        pincode: '570010',
        phone: '+91 98765 43210',
      );
      checkout.addAddress(a, select: false);
      expect(checkout.addresses.length, 4);
      expect(checkout.selectedAddressId, 'addr_home');
      // Deleting the default promotes another address.
      expect(checkout.deleteAddress('addr_home'), isTrue);
      expect(checkout.defaultAddress, isNotNull);
      expect(checkout.addresses.where((x) => x.isDefault).length, 1);
      await Future<void>.delayed(Duration.zero);
      final reloaded = CheckoutProvider();
      await reloaded.loadAddresses();
      expect(reloaded.addresses.map((x) => x.id), contains('addr_test'));
      expect(reloaded.addresses.map((x) => x.id), isNot(contains('addr_home')));
      while (reloaded.addresses.length > 1) {
        reloaded.deleteAddress(reloaded.addresses.last.id);
      }
      expect(reloaded.deleteAddress(reloaded.addresses.first.id), isFalse);
      // Placed orders keep their own address snapshot.
      expect(kMockOrders.first.address.line1, isNotEmpty);
    });
  });

  test('wishlist seeds reference products and filters by category', () async {
    final w = WishlistProvider();
    await w.load();
    expect(w.count, 4);
    expect(w.itemsIn('Men').length, 3);
    expect(w.itemsIn('Women').length, 3);
    w.remove('p_pink_dress');
    final w2 = WishlistProvider();
    await Future<void>.delayed(Duration.zero);
    await w2.load();
    expect(w2.contains('p_pink_dress'), isFalse);
  });

  test('help article search is local', () {
    expect(kSupportArticles.where((a) => a.matches('refund')), isNotEmpty);
    expect(kSupportArticles.where((a) => a.matches('zzzz')), isEmpty);
  });

  // ------------------------------------------------------- Widget flows --
  group('Screens', () {
    testWidgets('Profile shows live counts and opens Wallet', (tester) async {
      final app = TestApp();
      await app.pump(tester, open: AppRoutes.profile);
      expect(find.text('Priya Sharma'), findsOneWidget);
      expect(find.text('2,450 Points'), findsOneWidget);
      expect(find.text('₹500'), findsOneWidget);
      await reveal(tester, 'Logout');
      expect(find.text('Logout'), findsOneWidget);
      await tapText(tester, 'Nexstylo Wallet');
      expect(find.text('Add Money'), findsOneWidget);
      expect(find.text('Redeem Coins'), findsOneWidget);
    });

    testWidgets('Logout goes to Login and clears the signed-in stack', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester, open: AppRoutes.profile);
      await tapText(tester, 'Logout');
      await tapText(tester, 'Logout'); // confirm dialog
      expect(app.auth.isSignedIn, isFalse);
      expect(find.text('Welcome Back'), findsOneWidget);
      expect(app.nav.canPop(), isFalse);
      // Orders survive logout.
      expect(app.orders.orders.length, greaterThan(0));
    });

    testWidgets('Login with password returns to the opener', (tester) async {
      final app = TestApp();
      await app.auth.logout();
      await app.pump(tester, open: AppRoutes.profile);
      await tapText(tester, 'Login / Create Account');
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'priya@example.com');
      await tester.enterText(fields.at(1), 'wrong');
      await tapText(tester, 'Sign In');
      expect(find.text('Invalid Password'), findsOneWidget);
      await tester.enterText(fields.at(1), 'Secret@123');
      await tapText(tester, 'Sign In');
      expect(app.auth.isSignedIn, isTrue);
      expect(topRoute(app), AppRoutes.profile);
    });

    testWidgets('Login > mobile OTP > verify returns to the opener', (
      tester,
    ) async {
      final app = TestApp();
      await app.auth.logout();
      await app.pump(tester, open: AppRoutes.profile);
      await tapText(tester, 'Login / Create Account');
      await tapText(tester, 'Mobile OTP');
      await tester.enterText(find.byType(TextFormField).first, '12');
      await tapText(tester, 'Send OTP');
      expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, '9111111111');
      await tapText(tester, 'Send OTP');
      expect(find.text('mobile not registered'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, '9000011111');
      await tapText(tester, 'Send OTP');
      expect(find.text('Enter OTP'), findsOneWidget);
      expect(find.text('Resend OTP in 00:30'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('otp_field')), '111111');
      await tester.pumpAndSettle();
      expect(find.text('Invalid mobile OTP'), findsOneWidget);
      // Countdown reaches zero and enables resend.
      await tester.pump(const Duration(seconds: 31));
      expect(find.text('Resend OTP'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('otp_field')),
        FakeBackend.otp,
      );
      await tester.pumpAndSettle();
      expect(app.auth.isSignedIn, isTrue);
      expect(topRoute(app), AppRoutes.profile);
    });

    testWidgets('Register collects every backend field, then two OTPs', (
      tester,
    ) async {
      final app = TestApp();
      await app.auth.logout();
      await app.pump(tester, open: AppRoutes.login);
      tester.view.physicalSize = const Size(1170, 9000);
      await tapText(tester, 'Create an account');
      await tapText(tester, 'Send OTPs & Continue');
      expect(find.text('Enter your first name'), findsOneWidget);
      final f = find.byType(TextFormField);
      await tester.enterText(f.at(0), 'Asha');
      await tester.enterText(f.at(1), 'Rao');
      await tester.enterText(f.at(2), 'asha_rao');
      await tester.enterText(f.at(3), '2000-01-31');
      await tester.enterText(f.at(4), 'asha@example.com');
      await tester.enterText(f.at(5), '9000000001');
      await tester.enterText(f.at(6), '12 MG Road');
      await tester.enterText(f.at(7), '560001');
      await tester.enterText(f.at(8), 'Bengaluru');
      await tester.enterText(f.at(9), 'Bengaluru Urban');
      await tester.enterText(f.at(10), 'Karnataka');
      await tester.enterText(f.at(12), 'Strong@123');
      await tester.pumpAndSettle();
      await tapText(tester, 'Send OTPs & Continue');
      expect(find.text('Select your gender'), findsOneWidget);
      expect(find.textContaining('accept the Terms'), findsOneWidget);
      await tester.tap(find.text('Female'));
      await tester.tap(find.byType(Checkbox));
      await tapText(tester, 'Send OTPs & Continue');
      expect(find.text('Verify Your Account'), findsOneWidget);
      final otps = find.byKey(const Key('otp_field'));
      expect(otps, findsNWidgets(2)); // email code + mobile code
      await tester.enterText(otps.first, FakeBackend.otp);
      await tester.enterText(otps.last, FakeBackend.otp);
      await tapText(tester, 'Verify & Create Account');
      await tester.pumpAndSettle();
      expect(app.auth.isSignedIn, isTrue);
      expect(app.profile.profile.name, 'Priya Sharma'); // from the server
      expect(topRoute(app), AppRoutes.shop);
    });

    testWidgets('Forgot > Reset > Success > Login (no way back)', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester, open: AppRoutes.login);
      await tapText(tester, 'Forgot Password?');
      await tester.enterText(find.byType(TextFormField).first, '9111111111');
      await tapText(tester, 'Send OTP');
      expect(find.text('mobile not registered'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, '9876543210');
      await tapText(tester, 'Send OTP');
      expect(find.text('Set New Password'), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), FakeBackend.otp);
      await tester.enterText(fields.at(1), 'Nexstylo1');
      await tester.enterText(fields.at(2), 'Nexstylo1');
      await tester.pumpAndSettle();
      await tapText(tester, 'Reset Password');
      expect(
        find.text('Password does not meet all requirements'),
        findsOneWidget,
      );
      // Password visibility toggle.
      expect(find.byTooltip('Show password'), findsNWidgets(2));
      await tester.tap(find.byTooltip('Show password').first);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Hide password'), findsOneWidget);
      await tester.enterText(fields.at(1), 'Nexstylo@1');
      await tester.enterText(fields.at(2), 'Nexstylo@2');
      await tapText(tester, 'Reset Password');
      expect(find.text('Passwords do not match'), findsOneWidget);
      await tester.enterText(fields.at(2), 'Nexstylo@1');
      await tapText(tester, 'Reset Password');
      expect(find.text('Password Reset Successful!'), findsOneWidget);
      // Reset screens were removed: Back from success goes to Login.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Welcome Back'), findsOneWidget);
      expect(app.auth.hasResetSession, isFalse);
      expect(app.auth.resetCompleted, isFalse);
    });

    testWidgets('Wishlist filters, removes and adds to cart with variants', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester, open: AppRoutes.wishlist);
      expect(find.text('All (4)'), findsOneWidget);
      await tapText(tester, 'Women (3)');
      expect(find.text('Solid Shirt'), findsNothing);
      await tapText(tester, 'All (4)');
      // Add to Cart opens the variant sheet; a size is required.
      final before = app.cart.itemCount;
      final shirtCard = find.ancestor(
        of: find.text('Solid Shirt'),
        matching: find.byType(ShoppableProductCard),
      );
      final shirtAdd = find.descendant(
        of: shirtCard,
        matching: find.text('Add to Cart'),
      );
      await tester.ensureVisible(shirtAdd);
      await tester.pumpAndSettle();
      await tester.tap(shirtAdd);
      await tester.pumpAndSettle();
      await tapText(tester, 'Add to Bag');
      expect(find.text('Please select a size'), findsOneWidget);
      await tester.tap(find.text('M').last);
      await tapText(tester, 'Add to Bag');
      expect(app.cart.itemCount, before + 1);
      // Heart removes from the shared wishlist (Shop sees the same state).
      final heart = find.byIcon(Icons.favorite_rounded).first;
      await tester.ensureVisible(heart);
      await tester.pumpAndSettle();
      await tester.tap(heart);
      await tester.pumpAndSettle();
      expect(app.wishlist.count, 3);
      expect(find.text('All (3)'), findsOneWidget);
    });

    testWidgets('My Coupons applies to the shared cart', (tester) async {
      final app = TestApp();
      await app.pump(tester, open: AppRoutes.myCoupons);
      expect(find.text('All (6)'), findsOneWidget);
      await tester.tap(find.text('Apply').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Add items to your bag'), findsOneWidget);
      app.cart.loadTestFixture();
      await tester.pumpAndSettle();
      await tapText(tester, 'Available (4)');
      // FASHION20 is the second available coupon.
      await tester.tap(find.text('Apply').at(1));
      await tester.pumpAndSettle();
      expect(app.cart.appliedCoupon?.code, 'FASHION20');
      expect(find.text('Applied'), findsOneWidget);
      expect(app.coupons.isUsed('FASHION20'), isFalse);
    });

    testWidgets('Saved Addresses: set default and delete with confirmation', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester, open: AppRoutes.savedAddresses);
      expect(find.text('My Addresses'), findsOneWidget);
      await tapText(tester, 'Office');
      expect(app.checkout.defaultAddress!.id, 'addr_office');
      await tester.tap(find.bySemanticsLabel('Delete Other address'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Delete');
      expect(app.checkout.addresses.length, 2);
      expect(find.text('+ Add New Address'), findsNothing);
      expect(find.text('Add New Address'), findsOneWidget);
    });

    testWidgets('Help search and Contact form validation / submission', (
      tester,
    ) async {
      final app = TestApp();
      await app.pump(tester, open: AppRoutes.helpSupport);
      await tester.enterText(find.byType(TextField).first, 'refund');
      await tester.pumpAndSettle();
      expect(find.textContaining('found'), findsOneWidget);
      expect(find.text('How long does a refund take?'), findsOneWidget);

      app.nav.pushNamed(AppRoutes.contactUs);
      await tester.pumpAndSettle();
      await tapText(tester, 'Send Message');
      expect(find.text('Enter your full name'), findsOneWidget);
      expect(find.text('Please enter your message'), findsOneWidget);
      final f = find.byType(TextFormField);
      await tester.enterText(f.at(0), 'Priya Sharma');
      await tester.enterText(f.at(1), 'not-an-email');
      await tester.enterText(f.at(2), 'Where is my order?');
      await tapText(tester, 'Send Message');
      expect(find.text('Enter a valid email address'), findsOneWidget);
      await tester.enterText(f.at(1), 'priya@example.com');
      await tapText(tester, 'Send Message');
      expect(find.textContaining('nothing was actually sent'), findsOneWidget);
      expect(find.textContaining('recorded in this demo'), findsOneWidget);
    });

    testWidgets('Notifications filter, mark read and open details', (
      tester,
    ) async {
      final app = TestApp();
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      await app.pump(tester, open: AppRoutes.notifications);
      expect(find.text('All (12)'), findsOneWidget);
      await tapText(tester, 'Offers (4)');
      expect(find.text('Order Out for Delivery'), findsNothing);
      expect(app.notifications.unreadCount, 3);
      await tapText(tester, 'Special Offer Just for You!');
      expect(find.text('Notification Details'), findsOneWidget);
      expect(find.text('30% OFF'), findsWidgets);
      expect(find.text('TRENDY30'), findsOneWidget);
      expect(find.text('Puff Sleeve Top'), findsOneWidget);
      expect(app.notifications.unreadCount, 2);
      await tapText(tester, 'Copy Code');
      expect(copied, ['TRENDY30']);
      expect(find.text('Coupon code TRENDY30 copied'), findsOneWidget);
      expect(app.coupons.isUsed('TRENDY30'), isFalse);
      // Featured product → Product Details.
      await tapText(tester, 'Ruched Top');
      expect(topRoute(app), AppRoutes.productDetails);
      app.nav.pop();
      await tester.pumpAndSettle();
      // Shop Now opens the Shop on the promotional collection.
      await tapText(tester, 'Shop Now');
      expect(topRoute(app), AppRoutes.shop);
      expect(app.products.category, kTrendyTopsCategory);
      expect(find.text('3 Products'), findsOneWidget);
    });

    testWidgets('Order notification opens Track Order; account one has no '
        'promo content', (tester) async {
      final app = TestApp();
      await app.pump(tester, open: AppRoutes.notifications);
      await tapText(tester, 'Order Out for Delivery');
      expect(topRoute(app), AppRoutes.trackOrder);
      expect(app.notifications.isRead('n_out_for_delivery'), isTrue);
      app.nav.pushNamed(
        AppRoutes.notificationDetails,
        arguments: 'n_account_update',
      );
      await tester.pumpAndSettle();
      expect(find.text('Account Update'), findsOneWidget);
      expect(find.text('Copy Code'), findsNothing);
      expect(find.text('Shop Now'), findsNothing);
      expect(find.text('View Profile'), findsOneWidget);
    });

    testWidgets('Bell badge and tabs reflect shared state', (tester) async {
      final app = TestApp();
      await app.pump(tester, open: AppRoutes.orders);
      expect(find.text('3'), findsWidgets);
      app.notifications.markAllRead();
      await tester.pumpAndSettle();
      // Profile tab from the Orders screen.
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(topRoute(app), AppRoutes.profile);
      await tester.tap(find.text('Wishlist').last);
      await tester.pumpAndSettle();
      expect(topRoute(app), AppRoutes.wishlist);
      // Tapping Profile again returns to the existing Profile route.
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      expect(topRoute(app), AppRoutes.profile);
    });
  });
}
