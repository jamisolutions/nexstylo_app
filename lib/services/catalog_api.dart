import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/api/media_dtos.dart';

/// A product category with the gender list it was found in.
class CatalogCategory {
  /// Category `_id` — used for `GET get-product-by-catogary/:id`.
  final String id;
  final String name;
  final String image;
  final int count;

  const CatalogCategory({
    required this.id,
    required this.name,
    this.image = '',
    this.count = 0,
  });

  factory CatalogCategory.fromJson(Map<String, dynamic> j) => CatalogCategory(
    id: '${j['_id'] ?? ''}',
    name: '${j['name'] ?? ''}'.trim(),
    image: '${j['image'] ?? ''}',
    count: j['count'] is num ? (j['count'] as num).toInt() : 0,
  );
}

/// Public catalogue endpoints. All list endpoints use the backend envelope
/// `{success, count, pagination:{currentPage,totalPages,total,limit}, data}`.
class CatalogApi {
  CatalogApi._();

  static const int pageSize = 100;

  /// Safety cap so a runaway `totalPages` can never loop forever.
  static const int maxPages = 20;

  /// `GET get-unique-male-categories` / `get-unique-female-categories`.
  static Future<List<CatalogCategory>> categories({
    required bool women,
    ApiClient? api,
  }) async {
    final res = await (api ?? ApiClient.instance).get(
      women ? 'get-unique-female-categories' : 'get-unique-male-categories',
    );
    return [
      for (final e in res.list)
        if (e is Map) CatalogCategory.fromJson(Map<String, dynamic>.from(e)),
    ].where((c) => c.id.isNotEmpty && c.name.isNotEmpty).toList();
  }

  /// `GET get-all-semi-products-male|female` — every page.
  /// (These lists contain only `Male` / `Female` products, never `Unisex`.)
  static Future<List<ApiProductSummary>> productsForGender({
    required bool women,
    ApiClient? api,
  }) => _allPages(
    women ? 'get-all-semi-products-female' : 'get-all-semi-products-male',
    api ?? ApiClient.instance,
  );

  /// `GET get-product-by-catogary/:id` — every page (includes Unisex).
  static Future<List<ApiProductSummary>> productsInCategory(
    String categoryId, {
    ApiClient? api,
  }) => _allPages(
    'get-product-by-catogary/$categoryId',
    api ?? ApiClient.instance,
  );

  /// `GET get-all-popular-products` (no pagination unless asked).
  static Future<List<ApiProductSummary>> popular({ApiClient? api}) async {
    final res = await (api ?? ApiClient.instance).get(
      'get-all-popular-products',
    );
    return productsFromResponse(res.body);
  }

  /// `GET get-filters/:categoryId` — the colour names used in the category.
  static Future<List<String>> filterColors(
    String categoryId, {
    ApiClient? api,
  }) async {
    final res = await (api ?? ApiClient.instance).get(
      'get-filters/$categoryId',
    );
    final filters = res.map['filters'];
    final colors = filters is Map ? filters['colors'] : null;
    return [
      if (colors is List)
        for (final c in colors)
          if ('$c'.trim().isNotEmpty) '$c'.trim(),
    ];
  }

  /// `POST get-product-on-filters` — SKUs of every product matching the
  /// server-side filters (colour names, sizes, category ids, price in rupees).
  static Future<Set<String>> filteredSkus({
    List<String> categoryIds = const [],
    List<String> colors = const [],
    List<String> sizes = const [],
    int minPrice = 0,
    int maxPrice = 0,
    ApiClient? api,
  }) async {
    final client = api ?? ApiClient.instance;
    final out = <String>{};
    var page = 1;
    var totalPages = 1;
    do {
      final res = await client.post(
        'get-product-on-filters',
        body: {
          if (categoryIds.isNotEmpty) 'categoryIds': categoryIds,
          if (colors.isNotEmpty) 'colors': colors,
          if (sizes.isNotEmpty) 'sizes': sizes,
          'minPrice': minPrice,
          'maxPrice': maxPrice,
          'page': page,
          'limit': pageSize,
        },
      );
      for (final p in productsFromResponse(res.body)) {
        if (p.productId.isNotEmpty) out.add(p.productId);
      }
      final pagination = res.map['pagination'];
      totalPages = pagination is Map && pagination['totalPages'] is num
          ? (pagination['totalPages'] as num).toInt()
          : 1;
      page++;
    } while (page <= totalPages && page <= maxPages);
    return out;
  }

  static Future<List<ApiProductSummary>> _allPages(
    String path,
    ApiClient api,
  ) async {
    final out = <ApiProductSummary>[];
    var page = 1;
    var totalPages = 1;
    do {
      final ApiResponse res;
      try {
        res = await api.get(path, query: {'page': page, 'limit': pageSize});
      } on ApiException {
        if (out.isNotEmpty) break; // keep what we already have
        rethrow;
      }
      out.addAll(productsFromResponse(res.body));
      final pagination = res.map['pagination'];
      totalPages = pagination is Map && pagination['totalPages'] is num
          ? (pagination['totalPages'] as num).toInt()
          : 1;
      page++;
    } while (page <= totalPages && page <= maxPages);
    return out;
  }
}
