import 'dart:async';
import 'package:flutter/material.dart';
import 'app.dart';
import 'core/config/app_config.dart';
import 'providers/combo_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/checkout_provider.dart';
import 'providers/exchange_return_provider.dart';
import 'providers/order_provider.dart';
import 'providers/product_provider.dart';
import 'providers/wishlist_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/wallet_provider.dart';
import 'providers/coupon_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/review_provider.dart';
import 'providers/support_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.load();

  // Create shared providers and hydrate persisted state (cart, wishlist,
  // orders) from SharedPreferences before the first frame.
  final productProvider = ProductProvider(remote: true);
  final wishlistProvider = WishlistProvider(remote: true);
  final cartProvider = CartProvider(remote: true);
  final checkoutProvider = CheckoutProvider(remote: true);
  final orderProvider = OrderProvider(remote: true);
  final exchangeReturnProvider = ExchangeReturnProvider(
    remote: true,
    ordersLoader: () async {
      await orderProvider.loadFromServer();
      return orderProvider.orders;
    },
  );
  final authProvider = AuthProvider();
  final profileProvider = ProfileProvider(remote: true);
  final walletProvider = WalletProvider(remote: true);
  final couponProvider = CouponProvider(remote: true);
  final notificationProvider = NotificationProvider();
  final reviewProvider = ReviewProvider(remote: true);
  final supportProvider = SupportProvider();
  final comboProvider = ComboProvider();

  await Future.wait([
    wishlistProvider.load(),
    cartProvider.load(),
    orderProvider.load(),
    exchangeReturnProvider.load(),
    checkoutProvider.loadAddresses(),
    authProvider.load(),
    profileProvider.load(),
    walletProvider.load(),
    couponProvider.load(),
    notificationProvider.load(),
    productProvider.loadRecentSearches(),
    reviewProvider.load(),
  ]);

  // Reviews written by the signed-in customer are matched by username.
  void syncReviewer() => reviewProvider.username = authProvider.username;
  authProvider.addListener(syncReviewer);
  syncReviewer();

  // The cart and wishlist belong to the account: load them on sign-in and
  // forget them on sign-out.
  var cartOwnerSignedIn = false;
  void syncAccountData() {
    final signedIn = authProvider.isSignedIn;
    if (signedIn == cartOwnerSignedIn) return;
    cartOwnerSignedIn = signedIn;
    if (signedIn) {
      unawaited(cartProvider.loadFromServer());
      unawaited(wishlistProvider.loadFromServer());
      unawaited(profileProvider.loadFromServer());
      unawaited(walletProvider.loadFromServer());
      unawaited(
        orderProvider.loadFromServer().then(
          (_) => exchangeReturnProvider.loadFromServer(orderProvider.orders),
        ),
      );
      unawaited(checkoutProvider.loadAddressesFromServer());
      unawaited(comboProvider.loadCart());
    } else {
      cartProvider.reset();
      wishlistProvider.reset();
      profileProvider.resetAccount();
      walletProvider.resetAccount();
      orderProvider.resetAccount();
      exchangeReturnProvider.resetAccount();
      supportProvider.resetAccount();
      comboProvider.reset();
      checkoutProvider.resetAccount();
    }
  }

  authProvider.addListener(syncAccountData);
  syncAccountData();

  // Products load in the background; the Shop shows a spinner meanwhile.
  unawaited(productProvider.loadCatalog());

  runApp(
    NexstyloApp(
      productProvider: productProvider,
      wishlistProvider: wishlistProvider,
      cartProvider: cartProvider,
      checkoutProvider: checkoutProvider,
      orderProvider: orderProvider,
      exchangeReturnProvider: exchangeReturnProvider,
      authProvider: authProvider,
      profileProvider: profileProvider,
      walletProvider: walletProvider,
      couponProvider: couponProvider,
      notificationProvider: notificationProvider,
      reviewProvider: reviewProvider,
      supportProvider: supportProvider,
      comboProvider: comboProvider,
    ),
  );
}
