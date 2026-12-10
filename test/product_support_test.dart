import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nexstylo/core/routes/app_router.dart';
import 'package:nexstylo/core/routes/app_routes.dart';
import 'package:nexstylo/core/theme/app_theme.dart';
import 'package:nexstylo/data/mock_pincodes.dart';
import 'package:nexstylo/data/mock_products.dart';
import 'package:nexstylo/data/mock_size_guide.dart';
import 'package:nexstylo/models/product_filter.dart';
import 'package:nexstylo/providers/cart_provider.dart';
import 'package:nexstylo/providers/checkout_provider.dart';
import 'package:nexstylo/providers/notification_provider.dart';
import 'package:nexstylo/providers/product_provider.dart';
import 'package:nexstylo/providers/profile_provider.dart';
import 'package:nexstylo/providers/review_provider.dart';
import 'package:nexstylo/providers/wishlist_provider.dart';
import 'package:nexstylo/screens/product/delivery_availability_screen.dart';
import 'support/fake_backend.dart';
import 'package:nexstylo/screens/product/size_guide_screen.dart';
import 'package:nexstylo/screens/product/write_review_screen.dart';

/// Screens 18–22: Shop filters, Size Guide, Reviews, Write a Review,
/// Delivery Availability.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WriteReviewScreen.submitDelay = Duration.zero;
    FakeBackend().install();
  });

  final solidCrew = productById('p_tee_solid_crew')!;

  group('Shop filter (screen 18) — provider', () {
    test('applyShopFilter filters and sorts the Shop list; clear resets', () {
      final p = ProductProvider();
      final all = p.resultCount;
      p.applyShopFilter(const ProductFilter(genders: {'Women'}));
      expect(p.filtered.every((x) => x.gender == 'Women'), isTrue);
      expect(p.resultCount, lessThan(all));
      expect(p.hasActiveFilters, isTrue);

      p.applyShopFilter(const ProductFilter(sort: ListingSort.priceHighLow));
      final prices = p.filtered.map((x) => x.priceP).toList();
      expect(prices, ([...prices]..sort()).reversed.toList());

      p.clearFilters();
      expect(p.resultCount, all);
      expect(p.shopFilter.activeCount, 0);
    });

    test('filteredWith previews without applying', () {
      final p = ProductProvider();
      final preview = p.filteredWith(
        const ProductFilter(categories: {'Dresses'}),
      );
      expect(preview, hasLength(2));
      expect(p.resultCount, kMockProducts.length);
    });
  });

  group('Size Guide data', () {
    test('cm → inch conversion', () {
      const chest = ChartColumn('Chest');
      expect(SizeChart.format([92, 96], chest, inch: false), '92 - 96');
      expect(SizeChart.format([92, 96], chest, inch: true), '36.2 - 37.8');
      expect(SizeChart.format([66], chest, inch: true), '26');
      const uk = ChartColumn('UK', convertible: false);
      expect(SizeChart.format([8], uk, inch: true), '8');
    });

    test('every gender has its charts', () {
      for (final g in kSizeGuideGenders) {
        expect(kSizeCharts[g], isNotEmpty);
        for (final (c, _) in kSizeGuideCategories[g]!) {
          expect(kSizeCharts[g]![c], isNotNull, reason: '$g $c');
        }
      }
    });

    test('product → chart mapping', () {
      final a = SizeGuideArgs.forProduct(solidCrew, size: 'M');
      expect((a.gender, a.category, a.highlightSize), ('Men', 'T-Shirts', 'M'));
      final shoes = SizeGuideArgs.forProduct(productById('p_sandals')!);
      expect((shoes.gender, shoes.category), ('Footwear', 'Women'));
    });
  });

  group('Pincodes', () {
    test('known, state-level and unserviceable lookups', () {
      expect(lookupPincode('560001')!.place, 'Bengaluru, Karnataka');
      expect(lookupPincode('560001')!.express, isNotNull);
      final regional = lookupPincode('591234')!;
      expect((regional.place, regional.serviceable), ('Karnataka', true));
      expect(regional.express, isNull);
      expect(lookupPincode('744101')!.serviceable, isFalse);
      expect(lookupPincode('990001'), isNull);
    });
  });

  group('ReviewProvider', () {
    test('validation, submit, edit without duplicates, helpful toggle', () {
      final rp = ReviewProvider();
      expect(
        rp
            .submit(
              product: solidCrew,
              author: 'Priya Sharma',
              rating: 0,
              title: '',
              text: 'short',
            )
            .keys,
        containsAll(['rating', 'title', 'text']),
      );
      final before = rp.reviewsFor(solidCrew).length;
      final ok = rp.submit(
        product: solidCrew,
        author: 'Priya Sharma',
        rating: 5,
        title: 'Love it',
        text: 'Really soft fabric and a great everyday fit.',
      );
      expect(ok, isEmpty);
      expect(rp.reviewsFor(solidCrew).length, before + 1);
      expect(rp.reviewsFor(solidCrew).first.isMine, isTrue);
      // Submitting again edits instead of duplicating.
      rp.submit(
        product: solidCrew,
        author: 'Priya Sharma',
        rating: 4,
        title: 'Updated',
        text: 'Still great after a few washes, slightly loose.',
      );
      expect(rp.reviewsFor(solidCrew).length, before + 1);
      expect(rp.myReview(solidCrew.id)!.title, 'Updated');
      expect(rp.summary(solidCrew).total, solidCrew.reviewCount + 1);

      final r = rp.reviewsFor(solidCrew)[1];
      final count = rp.helpfulCount(r);
      rp.toggleHelpful(r.id);
      expect(rp.helpfulCount(r), count + 1);
      rp.toggleHelpful(r.id);
      expect(rp.helpfulCount(r), count);
    });
  });

  group('Screens', () {
    final navKey = GlobalKey<NavigatorState>();
    late ProductProvider products;
    late ReviewProvider reviews;

    Future<void> pump(WidgetTester tester, String route, Object? args) async {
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
      products = ProductProvider();
      reviews = ReviewProvider();
      final wishlist = WishlistProvider();
      await tester.runAsync(wishlist.load);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: products),
            ChangeNotifierProvider.value(value: wishlist),
            ChangeNotifierProvider.value(value: reviews),
            ChangeNotifierProvider(create: (_) => CartProvider()),
            ChangeNotifierProvider(create: (_) => CheckoutProvider()),
            ChangeNotifierProvider(create: (_) => NotificationProvider()),
            ChangeNotifierProvider(create: (_) => ProfileProvider()),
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
      if (route != AppRoutes.shop) {
        navKey.currentState!.pushNamed(route, arguments: args);
        await tester.pumpAndSettle();
      }
    }

    Future<void> reveal(WidgetTester tester, Finder f) async {
      if (f.evaluate().isEmpty) {
        // Lazily built list: scroll up, then down, until it is built.
        final list = find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first;
        try {
          await tester.scrollUntilVisible(f, -250, scrollable: list);
        } on StateError {
          await tester.scrollUntilVisible(f, 250, scrollable: list);
        }
      }
      await tester.pumpAndSettle();
    }

    Future<void> tap(WidgetTester tester, Finder f) async {
      await reveal(tester, f);
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    testWidgets('Shop: Filters & Sort sheet filters the Shop catalogue', (
      tester,
    ) async {
      await pump(tester, AppRoutes.shop, null);
      final total = kMockProducts.length;
      expect(find.text('$total Products'), findsOneWidget);
      await tap(tester, find.text('Filter'));
      expect(find.text('Filters & Sort'), findsOneWidget);
      await tap(tester, find.text('Women').last);
      final women = kMockProducts.where((p) => p.gender == 'Women').length;
      expect(find.text('Apply Filters ($women Results)'), findsOneWidget);
      await tap(tester, find.textContaining('Apply Filters'));
      expect(find.text('$women Products'), findsOneWidget);
      expect(find.text('Filter (1)'), findsOneWidget);
      // Cancel keeps the applied filter.
      await tap(tester, find.text('Filter (1)'));
      await tap(tester, find.text('Reset All'));
      await tap(tester, find.text('Cancel'));
      expect(find.text('$women Products'), findsOneWidget);
    });

    testWidgets('Product details links open Size Guide, Reviews, Delivery', (
      tester,
    ) async {
      await pump(tester, AppRoutes.productDetails, solidCrew);
      await tap(tester, find.text('Size Guide'));
      expect(find.text('T-Shirt Size Chart'), findsOneWidget);
      navKey.currentState!.pop();
      await tester.pumpAndSettle();
      await tap(tester, find.text('See all').first);
      expect(find.text('Product Reviews'), findsOneWidget);
      navKey.currentState!.pop();
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '560001');
      await tap(tester, find.text('Check'));
      expect(find.text('Delivery Availability'), findsOneWidget);
      expect(find.text('Bengaluru, Karnataka'), findsOneWidget);
    });

    testWidgets('Size Guide: CM/INCH, gender and category switching', (
      tester,
    ) async {
      await pump(tester, AppRoutes.sizeGuide, null);
      expect(find.text('92 - 96'), findsOneWidget);
      await tap(tester, find.text('INCH'));
      expect(find.text('36.2 - 37.8'), findsOneWidget);
      expect(find.text('Chest\n(in)'), findsOneWidget);
      await tap(tester, find.text('CM'));
      await tap(tester, find.text('Women'));
      expect(find.text('XS'), findsOneWidget);
      await tap(tester, find.text('Jeans'));
      expect(find.text('Jeans Size Chart'), findsOneWidget);
      expect(find.text('Waist\n(cm)'), findsOneWidget);
      await tap(tester, find.text('Footwear'));
      expect(find.text("Men's Footwear Size Chart"), findsOneWidget);
    });

    testWidgets('Reviews: filter, helpful, write → appears on reviews', (
      tester,
    ) async {
      await pump(tester, AppRoutes.productReviews, solidCrew);
      final all = reviews.reviewsFor(solidCrew);
      final photos = all.where((r) => r.hasPhotos).length;
      expect(find.text('All Reviews (${all.length})'), findsOneWidget);
      await tap(tester, find.text('With Photos ($photos)'));
      expect(find.text('Value for money'), findsNothing); // no photos
      await tap(tester, find.text('All Reviews (${all.length})'));

      await tap(tester, find.text('Helpful (24)'));
      expect(find.text('Helpful (25)'), findsOneWidget);

      // Write a Review: empty submit shows validation.
      await tap(tester, find.text('Write a Review'));
      await tap(tester, find.text('Submit Review'));
      expect(
        find.text('Please complete the highlighted fields'),
        findsOneWidget,
      );
      await reveal(tester, find.text('Please tap to rate'));
      expect(find.text('Please tap to rate'), findsOneWidget);
      expect(find.text('Add a review title'), findsOneWidget);

      await tap(tester, find.byTooltip('Good'));
      expect(find.text('Good'), findsWidgets);
      await tester.enterText(find.byType(TextField).at(0), 'Super comfy tee');
      await tester.enterText(
        find.byType(TextField).at(1),
        'Soft cotton, true to size and the colour holds after washing.',
      );
      await tester.pumpAndSettle();
      expect(find.text('15/60'), findsOneWidget);
      await tap(tester, find.text('True to Size'));
      await tap(tester, find.text('Yes, I recommend'));
      await tap(tester, find.text('Submit Review'));

      expect(find.text('Product Reviews'), findsOneWidget);
      expect(
        find.text('Thank you! Your review has been posted.'),
        findsOneWidget,
      );
      expect(find.text('Super comfy tee'), findsOneWidget);
      expect(find.text('Edit Your Review'), findsOneWidget);
      expect(reviews.reviewsFor(solidCrew).length, all.length + 1);
    });

    testWidgets('Delivery: validation, available, unavailable, error', (
      tester,
    ) async {
      await pump(
        tester,
        AppRoutes.deliveryAvailability,
        DeliveryArgs(product: solidCrew, color: 'Black', size: 'M'),
      );
      await tester.enterText(find.byType(TextField), '12345');
      await tap(tester, find.text('Check'));
      expect(find.text('Enter a valid 6-digit Indian pincode'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '560001');
      await tap(tester, find.text('Check'));
      await tester.pumpAndSettle();
      expect(find.text('Delivery Available'), findsOneWidget);
      expect(find.text('Bengaluru, Karnataka'), findsOneWidget);
      // expected_delivery_date from the backend, not a local estimate.
      expect(find.text('Sat, 20 Sep'), findsOneWidget);
      expect(find.text('Standard Delivery (4 days)'), findsOneWidget);
      await reveal(tester, find.text('Order Placed'));
      expect(find.text('Order Placed'), findsOneWidget);
      // The backend offers no express option.
      expect(find.text('Express Delivery'), findsNothing);

      await tap(tester, find.text('Change'));
      await tester.enterText(find.byType(TextField), '744101');
      await tap(tester, find.text('Check'));
      await tester.pumpAndSettle();
      expect(find.text('Delivery Not Available'), findsOneWidget);

      await tap(tester, find.text('Change'));
      await tester.enterText(find.byType(TextField), '500000');
      await tap(tester, find.text('Check'));
      await tester.pumpAndSettle();
      expect(find.text('Internal server error'), findsOneWidget);
    });
  });
}
