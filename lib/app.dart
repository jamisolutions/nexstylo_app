import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/routes/app_router.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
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
import 'providers/seller_provider.dart';
import 'providers/support_provider.dart';

/// Root application widget wiring all shared providers and routing.
class NexstyloApp extends StatelessWidget {
  final ProductProvider productProvider;
  final WishlistProvider wishlistProvider;
  final CartProvider cartProvider;
  final CheckoutProvider checkoutProvider;
  final OrderProvider orderProvider;
  final ExchangeReturnProvider exchangeReturnProvider;
  final AuthProvider authProvider;
  final ProfileProvider profileProvider;
  final WalletProvider walletProvider;
  final CouponProvider couponProvider;
  final NotificationProvider notificationProvider;

  /// Optional so existing harnesses keep working; created when omitted.
  final ReviewProvider? reviewProvider;

  /// Real support tickets; null in demo harnesses (demo contact form/chat).
  final SupportProvider? supportProvider;
  final ComboProvider? comboProvider;

  const NexstyloApp({
    super.key,
    required this.productProvider,
    required this.wishlistProvider,
    required this.cartProvider,
    required this.checkoutProvider,
    required this.orderProvider,
    required this.exchangeReturnProvider,
    required this.authProvider,
    required this.profileProvider,
    required this.walletProvider,
    required this.couponProvider,
    required this.notificationProvider,
    this.reviewProvider,
    this.supportProvider,
    this.comboProvider,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: productProvider),
        ChangeNotifierProvider.value(value: wishlistProvider),
        ChangeNotifierProvider.value(value: cartProvider),
        ChangeNotifierProvider.value(value: checkoutProvider),
        ChangeNotifierProvider.value(value: orderProvider),
        ChangeNotifierProvider.value(value: exchangeReturnProvider),
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider.value(value: profileProvider),
        ChangeNotifierProvider.value(value: walletProvider),
        ChangeNotifierProvider.value(value: couponProvider),
        ChangeNotifierProvider.value(value: notificationProvider),
        if (reviewProvider != null)
          ChangeNotifierProvider.value(value: reviewProvider!)
        else
          ChangeNotifierProvider(create: (_) => ReviewProvider()..load()),
        if (supportProvider != null)
          ChangeNotifierProvider.value(value: supportProvider!),
        if (comboProvider != null)
          ChangeNotifierProvider.value(value: comboProvider!),
        ChangeNotifierProvider(create: (_) => SellerProvider()..load()),
      ],
      child: MaterialApp(
        title: 'NEXSTYLO',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: AppRoutes.shop,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
