import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nexstylo/core/routes/app_router.dart';
import 'package:nexstylo/core/routes/app_routes.dart';
import 'package:nexstylo/core/theme/app_theme.dart';
import 'package:nexstylo/data/mock_products.dart';
import 'package:nexstylo/models/product_filter.dart';
import 'package:nexstylo/providers/cart_provider.dart';
import 'package:nexstylo/providers/notification_provider.dart';
import 'package:nexstylo/providers/product_provider.dart';
import 'package:nexstylo/providers/wishlist_provider.dart';
import 'package:nexstylo/screens/category/category_screen.dart';
import 'package:nexstylo/widgets/product/listing_product_card.dart';

/// Scrolls the screen's horizontal chip row until [f] is visible, then taps.
Future<void> tapInRow(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    120,
    scrollable: find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
        )
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Screens 14–17: search, results, filters & sort, category listing.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Catalogue search', () {
    final p = ProductProvider();

    test('t-shirt spellings all find the same T-shirts', () {
      final a = p.searchCatalogue('t-shirts').map((x) => x.id).toSet();
      expect(a, isNotEmpty);
      expect(p.searchCatalogue('tshirt').map((x) => x.id).toSet(), a);
      expect(p.searchCatalogue('tee').map((x) => x.id).toSet(), a);
      expect(a.every((id) => productById(id)!.type == 'T-shirts'), isTrue);
      // Count is derived from the catalogue, not hardcoded.
      expect(a.length, kMockProducts.where((x) => x.type == 'T-shirts').length);
    });

    test('"men" does not match women; "men shirts" excludes T-shirts', () {
      final men = p.searchCatalogue('men shirts');
      expect(men, isNotEmpty);
      expect(men.every((x) => x.gender == 'Men'), isTrue);
      expect(men.every((x) => x.type == 'Shirts'), isTrue);
      // "Regular Fit Shirt" style names must not be read as "t shirt".
      expect(
        p.searchCatalogue('shirts').any((x) => x.type == 'T-shirts'),
        isFalse,
      );
    });

    test('keywords, colours and categories match', () {
      expect(p.searchCatalogue('sneakers').first.id, 'p_classic_sneakers');
      expect(p.searchCatalogue('denim').map((x) => x.id), contains('p_jeans'));
      expect(
        p.searchCatalogue('maroon').map((x) => x.id),
        contains('p_tee_full_sleeve'),
      );
      expect(p.searchCatalogue('dresses'), hasLength(2));
      expect(p.searchCatalogue('zzzz'), isEmpty);
    });

    test('recent searches: add moves to top, clear empties', () {
      final r = ProductProvider();
      expect(r.recentSearches.first, 't-shirts');
      r.addRecentSearch('jeans');
      expect(r.recentSearches.first, 'jeans');
      expect(r.recentSearches.where((x) => x == 'jeans'), hasLength(1));
      r.clearRecentSearches();
      expect(r.recentSearches, isEmpty);
    });
  });

  group('ProductFilter', () {
    final all = kMockProducts;

    test('sorts correctly', () {
      List<int> prices(ListingSort s) =>
          ProductFilter(sort: s).apply(all).map((x) => x.priceP).toList();
      expect(
        prices(ListingSort.priceLowHigh),
        [...prices(ListingSort.priceLowHigh)]..sort(),
      );
      expect(
        prices(ListingSort.priceHighLow),
        ([...prices(ListingSort.priceHighLow)]..sort()).reversed.toList(),
      );
      final newest = const ProductFilter(sort: ListingSort.newest).apply(all);
      expect(
        newest.first.arrivalRank,
        all.map((x) => x.arrivalRank).reduce((a, b) => a > b ? a : b),
      );
      final rated = const ProductFilter(sort: ListingSort.rating).apply(all);
      for (var i = 1; i < rated.length; i++) {
        expect(rated[i - 1].rating >= rated[i].rating, isTrue);
      }
    });

    test('category, gender, size, colour and price filters', () {
      final f = const ProductFilter(
        categories: {'T-shirts'},
        genders: {'Women'},
        sizes: {'XS'},
        colors: {'Pink'},
      ).apply(all);
      expect(f.map((x) => x.id).toSet(), {
        'p_tee_oversized_women',
        'p_tee_ribbed_crop',
      });
      final cheap = const ProductFilter(maxPrice: 700).apply(all);
      expect(cheap.every((x) => x.priceP <= 70000), isTrue);
      // Max at the top of the slider means "no upper limit".
      expect(const ProductFilter().apply(all), hasLength(all.length));
      expect(
        const ProductFilter(
          categories: {'T-shirts'},
          genders: {'Men'},
        ).activeCount,
        2,
      );
    });
  });

  group('Screens', () {
    late ProductProvider products;
    late WishlistProvider wishlist;
    late CartProvider cart;
    final navKey = GlobalKey<NavigatorState>();

    Future<void> pump(WidgetTester tester, String route, Object? args) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      // Same convention as the other suites: Ahem-font overflow is a test
      // artifact.
      final original = FlutterError.onError;
      FlutterError.onError = (d) {
        if (d.exceptionAsString().contains('overflowed')) return;
        original?.call(d);
      };
      addTearDown(() => FlutterError.onError = original);
      products = ProductProvider();
      wishlist = WishlistProvider();
      cart = CartProvider();
      await tester.runAsync(wishlist.load);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: products),
            ChangeNotifierProvider.value(value: wishlist),
            ChangeNotifierProvider.value(value: cart),
            ChangeNotifierProvider(create: (_) => NotificationProvider()),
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

    testWidgets('Search: Clear All and recent search opens results', (
      tester,
    ) async {
      await pump(tester, AppRoutes.search, null);
      expect(find.text('Recent Searches'), findsOneWidget);
      await tester.tap(find.text('jeans').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('result'), findsWidgets);
      expect(find.byType(ListingProductCard), findsOneWidget);
      navKey.currentState!.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();
      expect(products.recentSearches, isEmpty);
      expect(find.text('Recent Searches'), findsNothing);
    });

    testWidgets('Search: typing + Enter opens results', (tester) async {
      await pump(tester, AppRoutes.search, null);
      await tester.enterText(find.byType(TextField), 'polo');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      final expected = products.searchCatalogue('polo').length;
      expect(find.textContaining('$expected results for'), findsOneWidget);
      expect(products.recentSearches.first, 'polo');
    });

    testWidgets('Results: gender chip, wishlist and cart use shared state', (
      tester,
    ) async {
      await pump(tester, AppRoutes.searchResults, 't-shirts');
      final total = products.searchCatalogue('t-shirts').length;
      expect(find.textContaining('$total results'), findsOneWidget);
      final women = products
          .searchCatalogue('t-shirts')
          .where((p) => p.gender == 'Women')
          .length;
      await tapInRow(tester, find.text('Women ($women)'));
      expect(find.textContaining('$women results'), findsOneWidget);

      final before = wishlist.count;
      await tester.tap(find.byType(ListingHeart).first);
      await tester.pumpAndSettle();
      expect(wishlist.count, before + 1);

      await tester.tap(find.text('Add to Cart').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('M').last);
      await tester.tap(find.text('Add to Bag'));
      await tester.pumpAndSettle();
      expect(cart.itemCount, 1);
    });

    testWidgets('Filters sheet: Cancel discards, Apply filters, Reset clears', (
      tester,
    ) async {
      await pump(tester, AppRoutes.searchResults, 't-shirts');
      final total = products.searchCatalogue('t-shirts').length;

      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();
      expect(find.text('Filters & Sort'), findsOneWidget);
      await tester.tap(find.text('Women').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.textContaining('$total results'), findsOneWidget);

      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Women').last);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Apply Filters'));
      await tester.pumpAndSettle();
      final women = products
          .searchCatalogue('t-shirts')
          .where((p) => p.gender == 'Women')
          .length;
      expect(find.textContaining('$women results'), findsOneWidget);
      expect(find.text('Filter (1)'), findsOneWidget);

      await tester.tap(find.text('Filter (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset All'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Apply Filters'));
      await tester.pumpAndSettle();
      expect(find.textContaining('$total results'), findsOneWidget);
    });

    testWidgets('Category: style chip, grid/list toggle, product count', (
      tester,
    ) async {
      await pump(tester, AppRoutes.category, CategoryArgs.menTshirts);
      final all = products.inCategory(gender: 'Men', type: 'T-shirts');
      expect(find.text("Men's T-Shirts"), findsOneWidget);
      expect(find.text('${all.length} Products'), findsOneWidget);

      await tapInRow(tester, find.text('Polo'));
      final polo = all.where((p) => p.style == 'Polo').length;
      expect(find.text('$polo Products'), findsOneWidget);
      expect(find.byType(ListingProductCard), findsNWidgets(polo));

      await tester.tap(find.byTooltip('List view'));
      await tester.pumpAndSettle();
      expect(find.byType(ListingProductTile), findsNWidgets(polo));
      expect(find.byType(ListingProductCard), findsNothing);
    });
  });
}
