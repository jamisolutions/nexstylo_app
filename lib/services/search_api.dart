import '../core/network/api_client.dart';
import '../models/api/media_dtos.dart';
import '../models/api/product_mapper.dart';
import '../models/product_model.dart';

/// A category matched by the quick-search box (`categories[]`).
class SearchCategoryHit {
  final String id;
  final String name;

  /// `Male` / `Female` as the backend sends it.
  final String gender;
  final String image;
  final int count;

  const SearchCategoryHit({
    required this.id,
    required this.name,
    required this.gender,
    this.image = '',
    this.count = 0,
  });
}

class QuickSearchResult {
  final List<Product> products;
  final List<SearchCategoryHit> categories;
  const QuickSearchResult(this.products, this.categories);
}

/// Facet values the backend derives from the text matches (`filters`).
class SearchFacets {
  final List<String> colors;
  final List<String> genders;
  final List<String> sizes;
  final num minPrice;
  final num maxPrice;
  const SearchFacets({
    this.colors = const [],
    this.genders = const [],
    this.sizes = const [],
    this.minPrice = 0,
    this.maxPrice = 0,
  });
}

class SearchResult {
  final List<Product> products;
  final SearchFacets facets;
  const SearchResult(this.products, this.facets);
}

/// `GET search/quick` and `GET search` (both public).
class SearchApi {
  SearchApi._();

  static const int pageSize = 100;
  static const int maxPages = 10;

  /// `GET search/quick?q=` — up to 6 products and 4 categories.
  static Future<QuickSearchResult> quick(String q, {ApiClient? api}) async {
    final res = await (api ?? ApiClient.instance).get(
      'search/quick',
      query: {'q': q},
    );
    final categories = [
      for (final e
          in (res.map['categories'] is List
              ? res.map['categories'] as List
              : const []))
        if (e is Map)
          SearchCategoryHit(
            id: '${e['_id'] ?? ''}',
            name: '${e['name'] ?? ''}',
            gender: '${e['gender'] ?? ''}',
            image: '${e['image'] ?? ''}',
            count: e['count'] is num ? (e['count'] as num).toInt() : 0,
          ),
    ];
    return QuickSearchResult(_products(res.list), categories);
  }

  /// `GET search?q=&gender=&colors=&sizes=&minPrice=&maxPrice=` — all pages.
  /// Multi-value filters are comma separated, exactly as the backend parses
  /// them. Only in-stock products are returned.
  static Future<SearchResult> search(
    String q, {
    Set<String> genders = const {},
    Set<String> colors = const {},
    Set<String> sizes = const {},
    num? minPrice,
    num? maxPrice,
    ApiClient? api,
  }) async {
    final client = api ?? ApiClient.instance;
    final products = <Product>[];
    var facets = const SearchFacets();
    var page = 1;
    var totalPages = 1;
    do {
      final res = await client.get(
        'search',
        query: {
          'q': q,
          if (genders.isNotEmpty) 'gender': genders.join(','),
          if (colors.isNotEmpty) 'colors': colors.join(','),
          if (sizes.isNotEmpty) 'sizes': sizes.join(','),
          if (minPrice != null && minPrice > 0) 'minPrice': minPrice,
          if (maxPrice != null && maxPrice > 0) 'maxPrice': maxPrice,
          'page': page,
          'limit': pageSize,
        },
      );
      products.addAll(_products(res.list));
      final f = res.map['filters'];
      if (page == 1 && f is Map) {
        final price = f['sale_price'];
        facets = SearchFacets(
          colors: _strings(f['colors']),
          genders: _strings(f['genders']),
          sizes: _strings(f['sizes']),
          minPrice: price is Map && price['minPrice'] is num
              ? price['minPrice'] as num
              : 0,
          maxPrice: price is Map && price['maxPrice'] is num
              ? price['maxPrice'] as num
              : 0,
        );
      }
      final pg = res.map['pagination'];
      totalPages = pg is Map && pg['totalPages'] is num
          ? (pg['totalPages'] as num).toInt()
          : 1;
      page++;
    } while (page <= totalPages && page <= maxPages);
    return SearchResult(products, facets);
  }

  static List<String> _strings(dynamic v) => [
    for (final e in (v is List ? v : const []))
      if ('$e'.trim().isNotEmpty) '$e'.trim(),
  ];

  static List<Product> _products(List<dynamic> rows) => [
    for (final e in rows)
      if (e is Map)
        productFromApi(
          ApiProductSummary.fromJson(Map<String, dynamic>.from(e)),
        ),
  ];
}
