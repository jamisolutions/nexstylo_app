import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../data/mock_products.dart';
import '../models/api/media_dtos.dart';
import '../models/api/product_mapper.dart';
import '../models/product_filter.dart';
import '../models/product_model.dart';
import '../services/catalog_api.dart';
import '../services/product_api.dart';
import '../services/search_api.dart';

enum SortOption { featured, priceLowHigh, priceHighLow, discount, rating }

extension SortOptionX on SortOption {
  String get label {
    switch (this) {
      case SortOption.featured:
        return 'Featured';
      case SortOption.priceLowHigh:
        return 'Price: Low to High';
      case SortOption.priceHighLow:
        return 'Price: High to Low';
      case SortOption.discount:
        return 'Discount';
      case SortOption.rating:
        return 'Customer Rating';
    }
  }
}

/// Owns the catalogue plus the active category / sort / search filters.
class ProductProvider extends ChangeNotifier {
  /// [remote] loads the catalogue from the backend ([loadCatalog]); otherwise
  /// the bundled demo products are used (tests / offline demos).
  ProductProvider({this.remote = false, ApiClient? api})
    : _api = api,
      _all = remote ? const [] : List.unmodifiable(kMockProducts);

  final bool remote;
  final ApiClient? _api;
  List<Product> _all;

  bool _loading = false;
  String? _loadError;
  List<String> _apiCategories = const [];
  Map<String, String> _categoryIds = const {}; // name -> Mongo id
  final Map<String, List<String>> _colorNames = {};
  final Map<String, Set<String>> _filterIdCache = {};

  bool get isLoading => _loading;
  String? get loadError => _loadError;

  /// Category chips: backend categories when remote, demo chips otherwise.
  List<String> get categoryChips =>
      remote ? ['All', 'Women', 'Men', ..._apiCategories] : kCategories;

  final Map<String, ProductDetail> _details = {};

  /// Cached detail for [productId] (SKU), if it has been loaded.
  ProductDetail? detailFor(String productId) => _details[productId];

  /// Loads the product page data (sizes + stock, description, images, colour
  /// variants, related products) and its reviews, then updates the catalogue
  /// entry so listing cards share it. Returns null for demo products or when
  /// the detail request fails (the list card stays usable).
  Future<ProductDetail?> loadDetail(Product base) async {
    if (!remote || base.dbId.isEmpty) return null;
    final cached = _details[base.id];
    if (cached != null) return cached;
    final api = _api ?? ApiClient.instance;
    try {
      final d = await ProductApi.detail(base, api: api);
      var product = d.product;
      try {
        final rv = await ProductApi.reviews(base.dbId, api: api);
        product = product.copyWith(
          reviews: rv.reviews,
          reviewCount: rv.reviews.length,
          rating: rv.average,
          ratingDistribution: rv.distribution,
        );
      } on ApiException {
        // Reviews are optional; keep the page usable without them.
      }
      final full = ProductDetail(
        product: product,
        colorVariants: d.colorVariants,
        related: d.related,
      );
      _details[base.id] = full;
      _all = List.unmodifiable([
        for (final p in _all) p.id == base.id ? product : p,
      ]);
      notifyListeners();
      return full;
    } on ApiException {
      return null;
    }
  }

  /// Loads categories and products from the backend.
  ///
  /// The gender lists never include `Unisex` products, so category lists are
  /// merged in too (every product belongs to a category). Products are
  /// de-duplicated by `product_id`.
  Future<void> loadCatalog() async {
    if (!remote || _loading) return;
    _loading = true;
    _loadError = null;
    notifyListeners();
    try {
      final api = _api ?? ApiClient.instance;
      final cats = await Future.wait([
        CatalogApi.categories(women: false, api: api),
        CatalogApi.categories(women: true, api: api),
      ]);
      final categories = <String, CatalogCategory>{
        for (final c in [...cats[0], ...cats[1]]) c.id: c,
      };
      final byGender = await Future.wait([
        CatalogApi.productsForGender(women: false, api: api),
        CatalogApi.productsForGender(women: true, api: api),
      ]);
      final perCategory = await Future.wait([
        for (final c in categories.values)
          CatalogApi.productsInCategory(c.id, api: api).then((l) => (c, l)),
      ]);

      final names = <String, Set<String>>{}; // product_id -> category names
      final summaries = <String, ApiProductSummary>{};
      for (final (c, list) in perCategory) {
        for (final s in list) {
          names.putIfAbsent(s.productId, () => {}).add(c.name);
          summaries[s.productId] = s;
        }
      }
      for (final s in [...byGender[0], ...byGender[1]]) {
        summaries.putIfAbsent(s.productId, () => s);
      }
      _all = List.unmodifiable([
        for (final e in summaries.entries)
          if (e.key.isNotEmpty)
            productFromApi(e.value, categories: names[e.key] ?? const {}),
      ]);
      _apiCategories = {for (final c in categories.values) c.name}.toList();
      _categoryIds = {for (final c in categories.values) c.name: c.id};
      if (_category != 'All' && !categoryChips.contains(_category)) {
        _category = 'All';
      }
    } on ApiException catch (e) {
      _loadError = e.message;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  String _category = 'All';
  SortOption _sort = SortOption.featured;
  String _search = '';
  PriceBucket _priceBucket = PriceBucket.all;
  bool _onlyDiscounted = false;

  String get category => _category;
  SortOption get sort => _sort;
  String get search => _search;
  PriceBucket get priceBucket => _priceBucket;
  bool get onlyDiscounted => _onlyDiscounted;

  /// Filters & Sort sheet selection for the Shop (screen 18).
  ProductFilter _shopFilter = const ProductFilter();
  ProductFilter get shopFilter => _shopFilter;

  bool get hasActiveFilters =>
      _priceBucket != PriceBucket.all ||
      _onlyDiscounted ||
      _shopFilter.activeCount > 0;

  List<Product> get all => _all;

  List<Product> get filtered => filteredWith(_shopFilter);

  /// The Shop list with [shopFilter] swapped for [sheet] — used by the
  /// Filters & Sort sheet to preview its result count before applying.
  List<Product> filteredWith(ProductFilter sheet) {
    Iterable<Product> list = _all;

    if (_category != 'All') {
      list = list.where((p) => p.categories.contains(_category));
    }
    if (_search.trim().isNotEmpty) {
      final q = _search.trim().toLowerCase();
      list = list.where(
        (p) =>
            p.name.toLowerCase().contains(q) ||
            p.subtitle.toLowerCase().contains(q) ||
            p.brand.toLowerCase().contains(q),
      );
    }
    if (_onlyDiscounted) {
      list = list.where((p) => p.hasDiscount);
    }
    list = list.where((p) => _priceBucket.matches(p.priceP));
    list = list.where(sheet.matches);

    final result = list.toList();
    // A sort chosen in the Filters & Sort sheet takes precedence.
    if (sheet.isSorted) return sheet.sortProducts(result);
    switch (_sort) {
      case SortOption.featured:
        break;
      case SortOption.priceLowHigh:
        result.sort((a, b) => a.priceP.compareTo(b.priceP));
        break;
      case SortOption.priceHighLow:
        result.sort((a, b) => b.priceP.compareTo(a.priceP));
        break;
      case SortOption.discount:
        result.sort((a, b) => b.discountPercent.compareTo(a.discountPercent));
        break;
      case SortOption.rating:
        result.sort((a, b) => b.rating.compareTo(a.rating));
        break;
    }
    return result;
  }

  int get resultCount => filtered.length;

  /// Simple recommendation list (everything except [excludeId]).
  List<Product> recommendations({String? excludeId, int limit = 6}) {
    return _all.where((p) => p.id != excludeId).take(limit).toList();
  }

  void setCategory(String value) {
    if (_category == value) return;
    _category = value;
    notifyListeners();
  }

  void setSort(SortOption value) {
    _sort = value;
    notifyListeners();
  }

  void setSearch(String value) {
    _search = value;
    notifyListeners();
  }

  void clearSearch() {
    if (_search.isEmpty) return;
    _search = '';
    notifyListeners();
  }

  void applyFilters({PriceBucket? priceBucket, bool? onlyDiscounted}) {
    _priceBucket = priceBucket ?? _priceBucket;
    _onlyDiscounted = onlyDiscounted ?? _onlyDiscounted;
    notifyListeners();
  }

  void clearFilters() {
    _priceBucket = PriceBucket.all;
    _onlyDiscounted = false;
    _shopFilter = const ProductFilter();
    notifyListeners();
  }

  /// Applies the Filters & Sort sheet selection to the Shop.
  void applyShopFilter(ProductFilter filter) {
    _shopFilter = filter;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Search (screens 14–17): catalogue search, listing filters, recent searches.
  // ---------------------------------------------------------------------------

  static const _recentKey = 'nexstylo_recent_searches_v1';
  static const int maxRecentSearches = 8;

  /// First-launch recent searches (reference 14.png).
  static const List<String> defaultRecentSearches = [
    't-shirts',
    'men shirts',
    'sneakers',
    'jeans',
    'kurtis',
  ];

  late final List<String> _recentSearches = [
    if (!remote) ...defaultRecentSearches,
  ];

  List<String> get recentSearches => List.unmodifiable(_recentSearches);

  Future<void> loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_recentKey);
    _recentSearches
      ..clear()
      ..addAll(stored ?? (remote ? const <String>[] : defaultRecentSearches));
    notifyListeners();
  }

  /// Moves [query] to the top of the recent searches.
  void addRecentSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    _recentSearches
      ..removeWhere((r) => r.toLowerCase() == q.toLowerCase())
      ..insert(0, q);
    if (_recentSearches.length > maxRecentSearches) {
      _recentSearches.removeRange(maxRecentSearches, _recentSearches.length);
    }
    _persistRecent();
    notifyListeners();
  }

  void removeRecentSearch(String query) {
    if (_recentSearches.remove(query)) {
      _persistRecent();
      notifyListeners();
    }
  }

  void clearRecentSearches() {
    if (_recentSearches.isEmpty) return;
    _recentSearches.clear();
    _persistRecent();
    notifyListeners();
  }

  Future<void> _persistRecent() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_recentKey, _recentSearches);
  }

  /// Catalogue products matching [query], most relevant first. Matches
  /// names, subtitles, brand, product type, style, gender, categories,
  /// colours and keywords. Every query word must match (word-prefix match,
  /// so "men" does not match "women"); plurals and "tee"/"t shirt" spellings
  /// are normalised.
  List<Product> searchCatalogue(String query) {
    if (remote) {
      final cached = _searchCache[_key(query)];
      if (cached != null) return _merge(cached);
    }
    return _localSearch(query);
  }

  List<Product> _localSearch(String query) {
    final terms = searchTokens(query);
    if (terms.isEmpty) return const [];
    final scored = <(Product, int)>[];
    for (final p in _all) {
      final score = _score(p, terms);
      if (score > 0) scored.add((p, score));
    }
    // Stable: equal scores keep catalogue order.
    final indexed = scored.asMap().entries.toList()
      ..sort((a, b) {
        final c = b.value.$2.compareTo(a.value.$2);
        if (c != 0) return c;
        // Ties: more popular first, then catalogue order.
        final m = b.value.$1.monthlyBought.compareTo(a.value.$1.monthlyBought);
        return m != 0 ? m : a.key.compareTo(b.key);
      });
    return indexed.map((e) => e.value.$1).toList();
  }

  // ---- Backend search -------------------------------------------------------

  final Map<String, List<Product>> _searchCache = {};
  final Map<String, QuickSearchResult> _quickCache = {};
  final Map<String, Set<String>> _sizeIdCache = {};
  SearchFacets _facets = const SearchFacets();

  /// Facets (colours, sizes, genders, price range) of the last text search.
  SearchFacets get searchFacets => _facets;

  static String _key(String q) => q.trim().toLowerCase();

  /// Search results keep the richer catalogue entry when we have one.
  List<Product> _merge(List<Product> found) {
    final byId = {for (final p in _all) p.id: p};
    return [
      for (final p in found)
        if (byId[p.id] case final known?)
          known.colors.isEmpty && p.colors.isNotEmpty
              ? known.copyWith(colors: p.colors)
              : known
        else
          p,
    ];
  }

  /// Runs `GET search?q=` (remote mode) and caches the result; listeners are
  /// notified so screens switch from the local fallback to server results.
  Future<void> searchRemote(String query) async {
    final key = _key(query);
    if (!remote || key.isEmpty || _searchCache.containsKey(key)) return;
    try {
      final r = await SearchApi.search(query.trim(), api: _api);
      _searchCache[key] = r.products;
      _facets = r.facets;
      notifyListeners();
    } on ApiException {
      // Keep the local fallback.
    }
  }

  /// Ids of products in [query]'s results that come in one of [sizes]
  /// (`GET search?sizes=`): listing cards carry no sizes, so the size filter
  /// is answered by the backend. Null when it cannot be determined.
  Future<Set<String>?> idsWithSizes(String query, Set<String> sizes) async {
    if (!remote || sizes.isEmpty) return null;
    final key = '${_key(query)}|${(sizes.toList()..sort()).join(',')}';
    final cached = _sizeIdCache[key];
    if (cached != null) return cached;
    try {
      final r = await SearchApi.search(query.trim(), sizes: sizes, api: _api);
      return _sizeIdCache[key] = {for (final p in r.products) p.id};
    } on ApiException {
      return null;
    }
  }

  /// SKUs matching the colour / size / price parts of [f] for a category
  /// listing (`get-filters` + `POST get-product-on-filters`). Listing cards
  /// carry no colours or sizes, so the backend answers those. [type] is the
  /// category name (null = all categories). Null when no server-side filter
  /// is active or it cannot be determined.
  Future<Set<String>?> idsForFilter(String? type, ProductFilter f) async {
    if (!remote || (f.colors.isEmpty && f.sizes.isEmpty)) return null;
    final api = _api ?? ApiClient.instance;
    final catIds = type == null
        ? _categoryIds.values.toList()
        : [if (_categoryIds[type] != null) _categoryIds[type]!];
    final key =
        '$type|${(f.colors.toList()..sort()).join(',')}|'
        '${(f.sizes.toList()..sort()).join(',')}|${f.minPrice}|${f.maxPrice}';
    final cached = _filterIdCache[key];
    if (cached != null) return cached;
    try {
      var colorNames = <String>[];
      if (f.colors.isNotEmpty) {
        final names = <String>{};
        for (final id in catIds) {
          names.addAll(
            _colorNames[id] ??= await CatalogApi.filterColors(id, api: api),
          );
        }
        colorNames = [
          for (final n in names)
            if (f.colors.contains(colorFamilyOf(n))) n,
        ];
        if (colorNames.isEmpty) return _filterIdCache[key] = <String>{};
      }
      return _filterIdCache[key] = await CatalogApi.filteredSkus(
        categoryIds: type == null ? const [] : catIds,
        colors: colorNames,
        sizes: f.sizes.toList(),
        minPrice: f.minPrice,
        maxPrice: f.maxPrice < FilterOptions.maxPrice ? f.maxPrice : 0,
        api: api,
      );
    } on ApiException {
      return null;
    }
  }

  /// `GET search/quick?q=` for the live suggestions under the search box.
  Future<void> loadQuick(String query) async {
    final key = _key(query);
    if (!remote || key.isEmpty || _quickCache.containsKey(key)) return;
    try {
      _quickCache[key] = await SearchApi.quick(query.trim(), api: _api);
      notifyListeners();
    } on ApiException {
      // Suggestions are optional.
    }
  }

  /// Suggested products while typing: backend quick results when loaded,
  /// otherwise the local match.
  List<Product> suggestionsFor(String query, {int limit = 4}) {
    final quick = remote ? _quickCache[_key(query)] : null;
    if (quick != null) return _merge(quick.products).take(limit).toList();
    return _localSearch(query).take(limit).toList();
  }

  /// Categories matched by the quick search (remote mode, once loaded).
  List<SearchCategoryHit> categoryHitsFor(String query) =>
      _quickCache[_key(query)]?.categories ?? const [];

  /// Applies [filter] to [base] (defaults to the full catalogue).
  List<Product> refine(ProductFilter filter, {Iterable<Product>? base}) =>
      filter.apply(base ?? _all);

  /// Products for a category screen: [gender] and/or [type] (null = any).
  List<Product> inCategory({String? gender, String? type}) => _all
      .where(
        (p) =>
            (gender == null || p.gender == gender) &&
            (type == null || p.type == type),
      )
      .toList();

  int _score(Product p, List<String> terms) {
    final nameTokens = searchTokens('${p.name} ${p.type} ${p.style}').toSet();
    final otherTokens = searchTokens(
      [
        p.subtitle,
        p.brand,
        p.gender,
        ...p.categories,
        ...p.colors.map((c) => c.name),
        ...p.tags,
      ].join(' '),
    ).toSet();
    var score = 0;
    for (final t in terms) {
      if (nameTokens.contains(t)) {
        score += 6;
      } else if (nameTokens.any((w) => w.startsWith(t))) {
        score += 4;
      } else if (otherTokens.contains(t)) {
        score += 3;
      } else if (otherTokens.any((w) => w.startsWith(t))) {
        score += 1;
      } else {
        return 0; // every term must match
      }
    }
    return score;
  }

  /// Lower-cased, singularised search words.
  @visibleForTesting
  static List<String> searchTokens(String text) {
    var s = text.toLowerCase();
    s = s.replaceAll(RegExp(r"\bt[\s-]?shirts?\b"), 'tshirt');
    s = s.replaceAll(RegExp(r"\btees?\b"), 'tshirt');
    s = s.replaceAll(RegExp(r"'s\b"), '');
    return s
        .split(RegExp(r'[^a-z0-9]+'))
        .where((w) => w.isNotEmpty)
        .map(_singular)
        .toList();
  }

  static String _singular(String w) {
    if (w == 'mens') return 'men';
    if (w == 'womens') return 'women';
    const keep = {'jeans', 'dress', 'shorts', 'glasses', 'sunglasses'};
    if (keep.contains(w) || w.length <= 3) return w;
    if (RegExp(r'(sses|ches|shes|xes)$').hasMatch(w)) {
      return w.substring(0, w.length - 2); // dresses, watches
    }
    if (w.endsWith('ies')) return '${w.substring(0, w.length - 3)}y';
    if (w.endsWith('s') && !w.endsWith('ss')) {
      return w.substring(0, w.length - 1);
    }
    return w;
  }
}

enum PriceBucket { all, under1k, from1kTo2k, above2k }

extension PriceBucketX on PriceBucket {
  String get label {
    switch (this) {
      case PriceBucket.all:
        return 'All Prices';
      case PriceBucket.under1k:
        return 'Under ₹1,000';
      case PriceBucket.from1kTo2k:
        return '₹1,000 – ₹2,000';
      case PriceBucket.above2k:
        return 'Above ₹2,000';
    }
  }

  bool matches(int priceP) {
    switch (this) {
      case PriceBucket.all:
        return true;
      case PriceBucket.under1k:
        return priceP < 100000;
      case PriceBucket.from1kTo2k:
        return priceP >= 100000 && priceP <= 200000;
      case PriceBucket.above2k:
        return priceP > 200000;
    }
  }
}
