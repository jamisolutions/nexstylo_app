import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/utils/date_formatter.dart';
import '../models/api/media_dtos.dart';
import '../models/api/product_mapper.dart';
import '../models/api/product_mapper.dart' as mapper;
import '../models/coupon_model.dart';
import '../models/product_model.dart';
import '../models/product_variant_model.dart';

/// A product page's worth of data from `GET get-indetail-product/:sku`.
class ProductDetail {
  /// The list card enriched with description, images, sizes and stock.
  final Product product;

  /// Other colourways (separate backend products linked via `colors[]`).
  final List<Product> colorVariants;

  /// "Similar products" row (`relatedProducts`).
  final List<Product> related;

  const ProductDetail({
    required this.product,
    this.colorVariants = const [],
    this.related = const [],
  });
}

/// Customer reviews of a product plus the aggregate the backend does not send.
class ProductReviews {
  final List<Review> reviews;
  final double average;
  final RatingDistribution distribution;
  const ProductReviews(this.reviews, this.average, this.distribution);
}

/// Product detail + review reads (all public).
class ProductApi {
  ProductApi._();

  static int swatchFor(String name) => mapper.swatchFor(name);

  /// Throws [ApiException] (404 when the SKU does not exist).
  static Future<ProductDetail> detail(Product base, {ApiClient? api}) async {
    final res = await (api ?? ApiClient.instance).get(
      'get-indetail-product/${Uri.encodeComponent(base.id)}',
    );
    final j = res.map;
    final media = ApiProductDetailMedia.fromJson(j);

    // sizeRecords: [{sizeKey, sku_number, count}] already ordered XS..XXXL.
    final records = [
      for (final e
          in (j['sizeRecords'] is List ? j['sizeRecords'] as List : []))
        if (e is Map) Map<String, dynamic>.from(e),
    ];
    final sizes = [for (final r in records) '${r['sizeKey']}'];
    final colorNames = [
      for (final c in (j['color'] is List ? j['color'] as List : []))
        if ('$c'.trim().isNotEmpty) '$c'.trim(),
    ];
    final colors = [for (final c in colorNames) ColorOption(c, swatchFor(c))];
    final soldOut = [
      for (final r in records)
        if (r['count'] is! num || (r['count'] as num) <= 0) '${r['sizeKey']}',
    ];
    final unavailable = {
      for (final c in colorNames)
        for (final s in soldOut) '$c|$s',
    };

    final fabrics = [
      for (final f in (j['fabrics'] is List ? j['fabrics'] as List : []))
        if ('$f'.trim().isNotEmpty) '$f'.trim(),
    ];
    final tags = [
      for (final t in (j['tags'] is List ? j['tags'] as List : []))
        if ('$t'.trim().isNotEmpty) '$t'.trim(),
    ];
    final category = '${j['category_name'] ?? ''}'.trim();
    final description = '${j['description'] ?? ''}'.trim();

    final product = base.copyWith(
      description: description,
      images: media.gallery.isEmpty ? base.images : media.gallery,
      colors: colors,
      sizes: sizes,
      unavailableVariants: unavailable,
      inStock: records.isEmpty || records.any((r) => (r['count'] ?? 0) > 0),
      categories: {...base.categories, if (category.isNotEmpty) category},
      tags: tags,
      infoSections: {
        if (description.isNotEmpty) 'Product Details': description,
        if (fabrics.isNotEmpty) 'Material & Care': fabrics.join(', '),
      },
      productVideo: media.hasVideo ? media.productVideoUrl : '',
      sizeChartImage: media.sizeChart,
      offers: [
        for (final c in (j['coupons'] is List ? j['coupons'] as List : []))
          if (c is Map && '${c['couponCode'] ?? ''}'.isNotEmpty)
            Coupon.fromApi(Map<String, dynamic>.from(c)),
      ],
    );

    return ProductDetail(
      product: product,
      colorVariants: [
        for (final s in media.colorProducts)
          if (s.productId != base.id) productFromApi(s),
      ],
      related: [for (final s in media.relatedProducts) productFromApi(s)],
    );
  }

  /// `GET get-comments/:productDbId` — every page, newest first. The backend
  /// returns no average or star breakdown, so both are computed here.
  static Future<ProductReviews> reviews(
    String productDbId, {
    ApiClient? api,
  }) async {
    final client = api ?? ApiClient.instance;
    final rows = <Map<String, dynamic>>[];
    var page = 1;
    var totalPages = 1;
    do {
      final ApiResponse res;
      try {
        res = await client.get(
          'get-comments/$productDbId',
          query: {'page': page, 'limit': 100},
        );
      } on ApiException {
        if (rows.isNotEmpty) break;
        rethrow;
      }
      for (final e in res.list) {
        if (e is Map) rows.add(Map<String, dynamic>.from(e));
      }
      final pg = res.map['pagination'];
      totalPages = pg is Map && pg['totalPages'] is num
          ? (pg['totalPages'] as num).toInt()
          : 1;
      page++;
    } while (page <= totalPages && page <= 10);

    final reviews = <Review>[];
    final counts = List<int>.filled(6, 0);
    for (final r in rows) {
      final stars = ((r['stars'] as num?) ?? 0).round().clamp(1, 5);
      counts[stars]++;
      final posted = DateTime.tryParse('${r['createdAt'] ?? ''}')?.toLocal();
      reviews.add(
        Review(
          id: '${r['_id'] ?? ''}',
          author: '${r['username'] ?? 'Customer'}',
          rating: stars,
          title: '${r['reviewTitle'] ?? ''}',
          text: '${r['reviewText'] ?? ''}',
          date: posted == null ? '' : DateFormatter.dMonY(posted),
          postedOn: posted,
          verified: true, // only delivered-order buyers can review
        ),
      );
    }
    final n = reviews.length;
    int pct(int star) => n == 0 ? 0 : (counts[star] * 100 / n).round();
    final avg = n == 0 ? 0.0 : reviews.fold<int>(0, (a, r) => a + r.rating) / n;
    return ProductReviews(
      reviews,
      double.parse(avg.toStringAsFixed(1)),
      RatingDistribution(
        five: pct(5),
        four: pct(4),
        three: pct(3),
        two: pct(2),
        one: pct(1),
      ),
    );
  }
}
