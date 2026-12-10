import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/providers/product_provider.dart';
import 'package:nexstylo/services/product_api.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/fake_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('remote catalogue merges gender + category lists, paginated', () async {
    final fake = FakeBackend();
    final p = ProductProvider(remote: true, api: fake.api());
    expect(p.all, isEmpty);
    await p.loadCatalog();

    expect(p.loadError, isNull);
    final ids = p.all.map((e) => e.id).toSet();
    // M2 only exists on page 2; U1 is Unisex (absent from the gender lists).
    expect(ids, {'M1', 'M2', 'F1', 'U1'});

    final shirt = p.all.firstWhere((e) => e.id == 'M2');
    expect(shirt.dbId, 'db-M2');
    expect(shirt.priceP, 129950); // ₹1299.50 -> paise
    expect(shirt.mrpP, 149950);
    expect(shirt.images, ['products/M2.jpg']);
    expect(shirt.categories, containsAll(['Men', 'Shirts']));

    final hoodie = p.all.firstWhere((e) => e.id == 'U1');
    expect(hoodie.gender, 'Unisex');
    expect(hoodie.categories, containsAll(['Men', 'Women', 'Hoodies']));

    expect(p.categoryChips.take(3), ['All', 'Women', 'Men']);
    expect(p.categoryChips, containsAll(['Shirts', 'Dresses', 'Hoodies']));

    p.setCategory('Dresses');
    expect(p.filtered.map((e) => e.id), ['F1']);
    p.setCategory('Women');
    expect(p.filtered.map((e) => e.id).toSet(), {'F1', 'U1'});
  });

  detailTests();

  test('a failed load reports an error and keeps the app usable', () async {
    final fake = FakeBackend()..failCatalog = true;
    final p = ProductProvider(remote: true, api: fake.api());
    await p.loadCatalog();
    expect(p.loadError, isNotNull);
    expect(p.all, isEmpty);
    expect(p.isLoading, isFalse);
  });
}

void detailTests() {
  group('product detail', () {
    test('detail + reviews enrich the list card', () async {
      final fake = FakeBackend();
      final p = ProductProvider(remote: true, api: fake.api());
      await p.loadCatalog();
      final card = p.all.firstWhere((e) => e.id == 'M1');
      expect(card.sizes, isEmpty); // list cards have no sizes

      final d = await p.loadDetail(card);
      expect(d, isNotNull);
      final m1 = d!.product;
      expect(m1.description, 'A crisp cotton shirt.');
      expect(m1.images, ['products/M1.jpg', 'products/M1-b.jpg']);
      expect(m1.sizes, ['S', 'M', 'L']);
      // M has zero stock -> unavailable for the product's colour.
      expect(m1.isVariantAvailable('Navy Blue', 'M'), isFalse);
      expect(m1.isVariantAvailable('Navy Blue', 'S'), isTrue);
      expect(m1.colors.single.name, 'Navy Blue');
      expect(m1.infoSections['Material & Care'], 'Cotton, Linen');
      expect(m1.categories, contains('Shirts'));
      expect(m1.sizeChartImage, 'size/chart.png');

      // Reviews: 5,5,4,1 -> avg 3.75 -> 3.8 (one decimal), 4 reviews.
      expect(m1.reviewCount, 4);
      expect(m1.rating, 3.8);
      expect(m1.ratingDistribution.percentFor(5), 50);
      expect(m1.ratingDistribution.percentFor(4), 25);
      expect(m1.ratingDistribution.percentFor(1), 25);
      expect(m1.reviews.first.author, 'asha');
      expect(m1.reviews.first.title, 'Title 5');

      // Siblings exclude the product itself; related row is mapped too.
      expect(d.colorVariants.map((e) => e.id), ['M2']);
      expect(d.related.map((e) => e.id), ['F1']);

      // Catalogue entry is replaced and the result is cached.
      expect(p.all.firstWhere((e) => e.id == 'M1').sizes, ['S', 'M', 'L']);
      final calls = fake.calls.length;
      expect(await p.loadDetail(card), isNotNull);
      expect(fake.calls.length, calls);
    });

    test('unknown SKU yields null instead of throwing', () async {
      final fake = FakeBackend();
      final p = ProductProvider(remote: true, api: fake.api());
      await p.loadCatalog();
      final f1 = p.all.firstWhere((e) => e.id == 'F1');
      expect(await p.loadDetail(f1), isNull);
    });

    test('colour names map to swatches', () {
      expect(ProductApi.swatchFor('Navy Blue'), 0xFF1B2A49);
      expect(ProductApi.swatchFor('Jet Black'), 0xFF111111);
      expect(ProductApi.swatchFor('Color 3'), 0xFFBDBDBD);
    });
  });
}
