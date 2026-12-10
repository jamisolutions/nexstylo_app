import 'package:flutter_test/flutter_test.dart';
import 'package:nexstylo/providers/product_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'support/fake_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'server search replaces the local fallback and exposes facets',
    () async {
      final fake = FakeBackend();
      final p = ProductProvider(remote: true, api: fake.api());
      await p.loadCatalog();

      // Before the server answers, the local catalogue match is used.
      expect(p.searchCatalogue('shirt').map((e) => e.id).toSet(), {'M1', 'M2'});

      await p.searchRemote('Shirt');
      expect(fake.calls.where((c) => c == 'GET search').length, 1);
      final results = p.searchCatalogue('shirt');
      expect(results.map((e) => e.id), ['M1', 'M2']);
      // Search rows carry colour names -> swatches.
      expect(results.first.colors.single.name, 'Navy Blue');
      expect(p.searchFacets.sizes, ['S', 'M', 'L']);
      expect(p.searchFacets.maxPrice, 1299.5);

      // Cached: the same query does not hit the server again.
      await p.searchRemote('  shirt ');
      expect(fake.calls.where((c) => c == 'GET search').length, 1);
    },
  );

  test('size filter is answered by the backend (search?sizes=)', () async {
    final fake = FakeBackend();
    final p = ProductProvider(remote: true, api: fake.api());
    await p.loadCatalog();
    expect(await p.idsWithSizes('shirt', {'S'}), {'M1'});
    expect(await p.idsWithSizes('shirt', const {}), isNull);
  });

  test('quick suggestions and category hits come from search/quick', () async {
    final fake = FakeBackend();
    final p = ProductProvider(remote: true, api: fake.api());
    await p.loadCatalog();
    await p.loadQuick('shi');
    // 'shi' is not a hit on the fake server, so nothing is cached as a match.
    expect(p.categoryHitsFor('shi'), isEmpty);
    await p.loadQuick('shirt');
    expect(p.suggestionsFor('shirt').map((e) => e.id), ['M1']);
    final hit = p.categoryHitsFor('shirt').single;
    expect(hit.name, 'Shirts');
    expect(hit.gender, 'Male');
    expect(hit.count, 2);
  });

  test('remote mode starts with no fake recent searches', () async {
    final p = ProductProvider(remote: true, api: FakeBackend().api());
    expect(p.recentSearches, isEmpty);
    p.addRecentSearch('kurta');
    expect(p.recentSearches, ['kurta']);
  });
}
