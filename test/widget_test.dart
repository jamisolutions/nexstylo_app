import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:nexstylo/providers/auth_provider.dart';
import 'package:nexstylo/providers/coupon_provider.dart';
import 'package:nexstylo/providers/notification_provider.dart';
import 'package:nexstylo/providers/profile_provider.dart';
import 'package:nexstylo/providers/wallet_provider.dart';
import 'package:nexstylo/providers/cart_provider.dart';
import 'package:nexstylo/providers/product_provider.dart';
import 'package:nexstylo/providers/wishlist_provider.dart';
import 'package:nexstylo/screens/shop/shop_screen.dart';

/// Widget smoke test: the Shop screen renders branding, the product count and
/// a category chip.
void main() {
  testWidgets('Shop screen renders branding and product count', (tester) async {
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
        ],
        child: const MaterialApp(home: ShopScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('NEXSTYLO'), findsOneWidget);
    expect(find.text('29 Products'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Women'), findsOneWidget);
  });
}
