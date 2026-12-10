// Parsing of the image / media fields returned by the NEXSTYLO API.
//
// Scope: only fields named in the Image & Media integration spec are read.
// Raw values are kept as returned; resolve them for display with
// `buildImageUrl` (or render directly with `ProductImage` / `AppMedia`,
// which resolve internally). No network code lives here.
//
// Item-level `fromJson` constructors take the item object itself, so callers
// unwrap response envelopes. Endpoint helpers (`...FromResponse`) exist only
// where the spec documents the envelope (`data`, `data[0]`, ...).

import '../../core/utils/media_url.dart';

String _str(dynamic v) => v is String ? v.trim() : (v is num ? '$v' : '');

String? _strOrNull(dynamic v) {
  final s = _str(v);
  return s.isEmpty ? null : s;
}

num? _num(dynamic v) => v is num ? v : (v is String ? num.tryParse(v) : null);

Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : const {};

List<dynamic> _list(dynamic v) => v is List ? v : const [];

List<T> _mapList<T>(dynamic v, T Function(Map<String, dynamic>) f) => [
  for (final e in _list(v))
    if (e is Map) f(Map<String, dynamic>.from(e)),
];

List<String> _strList(dynamic v) => [
  for (final e in _list(v))
    if (_str(e).isNotEmpty) _str(e),
];

/// `json['data']` as a list (empty when absent / wrong type).
List<dynamic> dataList(dynamic json) => _list(_map(json)['data']);

// ---------------------------------------------------------------------------
// Banners
// ---------------------------------------------------------------------------

/// One banner with web + optional mobile media (image or video).
class BannerMedia {
  final String webBanner;
  final String mobileBanner;
  final Map<String, dynamic> raw;

  const BannerMedia({
    this.webBanner = '',
    this.mobileBanner = '',
    this.raw = const {},
  });

  factory BannerMedia.fromJson(Map<String, dynamic> j) => BannerMedia(
    webBanner: _str(j['webBanner']),
    mobileBanner: _str(j['mobileBanner']),
    raw: j,
  );

  /// Mobile app media: `mobileBanner`, falling back to `webBanner`.
  String get mobileFirst => firstMedia([mobileBanner, webBanner]);

  MediaKind get mobileKind => mediaKindOf(mobileFirst);
  MediaKind get webKind => mediaKindOf(webBanner);
  bool get isEmpty => mobileFirst.isEmpty;
}

/// `GET /banners/home`.
class HomeBanners {
  final List<BannerMedia> heroBanners;

  /// Web-only field per spec; may be an image or a video.
  final List<BannerMedia> timelineBanners;
  final List<BannerMedia> genderCardBanners;

  const HomeBanners({
    this.heroBanners = const [],
    this.timelineBanners = const [],
    this.genderCardBanners = const [],
  });

  /// Pass the `data` object (see [homeBannersFromResponse]).
  factory HomeBanners.fromJson(Map<String, dynamic> j) => HomeBanners(
    heroBanners: _mapList(j['heroBanners'], BannerMedia.fromJson),
    timelineBanners: _mapList(j['timelineBanners'], BannerMedia.fromJson),
    genderCardBanners: _mapList(j['genderCardBanners'], BannerMedia.fromJson),
  );
}

/// `GET /banners/home` → `{success, data: {heroBanners, timelineBanners,
/// genderCardBanners}}` (verified against the live API).
HomeBanners homeBannersFromResponse(dynamic json) =>
    HomeBanners.fromJson(_map(_map(json)['data']));

/// `GET /banners/hero/men` and `/banners/hero/women` → `data[0]`.
BannerMedia? heroBannerFromResponse(dynamic json) {
  final list = dataList(json);
  if (list.isEmpty || list.first is! Map) return null;
  return BannerMedia.fromJson(Map<String, dynamic>.from(list.first as Map));
}

/// `GET /banners/login` → `data.webBanner`. Returns null when the API sends
/// `data: null` (the live API currently does) — keep the bundled
/// login illustration in that case.
BannerMedia? loginBannerFromResponse(dynamic json) {
  final data = _map(_map(json)['data']);
  if (data.isEmpty) return null;
  return BannerMedia.fromJson(data);
}

// ---------------------------------------------------------------------------
// Categories — GET /get-unique-male-categories, /get-unique-female-categories
// ---------------------------------------------------------------------------

class CategoryImage {
  /// Category `_id` — the id used for `/get-product-by-catogary/:id`.
  final String id;
  final String image;
  final Map<String, dynamic> raw;

  const CategoryImage({required this.id, this.image = '', this.raw = const {}});

  factory CategoryImage.fromJson(Map<String, dynamic> j) =>
      CategoryImage(id: _str(j['_id']), image: _str(j['image']), raw: j);
}

/// `data[]` of the unique-categories endpoints.
List<CategoryImage> categoriesFromResponse(dynamic json) => [
  for (final e in dataList(json))
    if (e is Map) CategoryImage.fromJson(Map<String, dynamic>.from(e)),
];

// ---------------------------------------------------------------------------
// Products
// ---------------------------------------------------------------------------

/// Shared listing shape (semi-products, popular, by-category, filters,
/// search, cart, wishlist, ColorProducts, relatedProducts).
class ApiProductSummary {
  /// MongoDB `_id` — use ONLY for `/get-comments/:productDbId`.
  final String dbId;

  /// `product_id` — use for `/get-indetail-product/:id` and navigation.
  final String productId;
  final String name;
  final String mainimage;
  final num? regularPrice;
  final num? salePrice;

  /// Missing `in_stock` means in stock (documented assumption).
  final bool inStock;
  final Map<String, dynamic> raw;

  const ApiProductSummary({
    this.dbId = '',
    this.productId = '',
    this.name = '',
    this.mainimage = '',
    this.regularPrice,
    this.salePrice,
    this.inStock = true,
    this.raw = const {},
  });

  factory ApiProductSummary.fromJson(Map<String, dynamic> j) =>
      ApiProductSummary(
        dbId: _str(j['_id']),
        productId: _str(j['product_id']),
        name: _str(j['name']),
        mainimage: _str(j['mainimage']),
        regularPrice: _num(j['regular_price']),
        salePrice: _num(j['sale_price']),
        inStock: j['in_stock'] is bool ? j['in_stock'] as bool : true,
        raw: j,
      );
}

/// `data[]` of product listing endpoints, cart (`/get-cart-items`) and
/// wishlist (`/get-favourite-items`).
List<ApiProductSummary> productsFromResponse(dynamic json) => [
  for (final e in dataList(json))
    if (e is Map) ApiProductSummary.fromJson(Map<String, dynamic>.from(e)),
];

/// Media of `GET /get-indetail-product/:id` (pass the product object).
class ApiProductDetailMedia {
  final String mainimage;
  final List<String> images;
  final String productVideoUrl;
  final List<ApiProductSummary> colorProducts;
  final List<ApiProductSummary> relatedProducts;

  /// `sizechart` or `size_chart`, whichever is non-empty.
  final String sizeChart;
  final String howToMeasureImage;

  /// Kept raw: the spec names the field but not its shape.
  final dynamic howToMeasureSteps;

  const ApiProductDetailMedia({
    this.mainimage = '',
    this.images = const [],
    this.productVideoUrl = '',
    this.colorProducts = const [],
    this.relatedProducts = const [],
    this.sizeChart = '',
    this.howToMeasureImage = '',
    this.howToMeasureSteps,
  });

  factory ApiProductDetailMedia.fromJson(Map<String, dynamic> j) =>
      ApiProductDetailMedia(
        mainimage: _str(j['mainimage']),
        images: _strList(j['images']),
        productVideoUrl: _str(j['product_video_url']),
        colorProducts: _mapList(j['ColorProducts'], ApiProductSummary.fromJson),
        relatedProducts: _mapList(
          j['relatedProducts'],
          ApiProductSummary.fromJson,
        ),
        sizeChart: firstMedia([j['sizechart'], j['size_chart']]),
        howToMeasureImage: _str(j['how_to_measure_image']),
        howToMeasureSteps: j['how_to_measure_steps'],
      );

  /// Gallery images: `mainimage` first, then `images[]`, de-duplicated.
  List<String> get gallery {
    final out = <String>[];
    for (final v in [mainimage, ...images]) {
      if (v.isNotEmpty && !out.contains(v)) out.add(v);
    }
    return out;
  }

  bool get hasVideo => isVideoMedia(productVideoUrl);
}

// ---------------------------------------------------------------------------
// Reviews / users
// ---------------------------------------------------------------------------

/// `GET /get-comments/:productDbId` → `data[].profile` (reviewer avatar).
List<String?> reviewerProfilesFromResponse(dynamic json) => [
  for (final e in dataList(json)) _strOrNull(_map(e)['profile']),
];

/// `profile` of `/get-user-details` and `/check-login`. Pass the user object.
String? userProfileImage(Map<String, dynamic> user) =>
    _strOrNull(user['profile']);

// ---------------------------------------------------------------------------
// Orders — GET /get-user-orders → data[].product_details[]
// ---------------------------------------------------------------------------

class ApiOrderLineMedia {
  /// `line_item_id` — use for `/exchange-eligibility/:orderId/:lineItemId`.
  final String lineItemId;
  final String mainimage;
  final Map<String, dynamic> raw;

  const ApiOrderLineMedia({
    this.lineItemId = '',
    this.mainimage = '',
    this.raw = const {},
  });

  factory ApiOrderLineMedia.fromJson(Map<String, dynamic> j) =>
      ApiOrderLineMedia(
        lineItemId: _str(j['line_item_id']),
        mainimage: _str(j['mainimage']),
        raw: j,
      );
}

/// Line items of one order object (`data[i]`).
List<ApiOrderLineMedia> orderLinesFromJson(Map<String, dynamic> order) =>
    _mapList(order['product_details'], ApiOrderLineMedia.fromJson);

// ---------------------------------------------------------------------------
// Trending videos — GET /trending-videos → data[]
// ---------------------------------------------------------------------------

class ApiTrendingVideo {
  final String videoKey;

  /// Parsed when `linkedProduct` is an object.
  final ApiProductSummary? linkedProduct;

  /// NEEDS CONFIRMATION: set when `linkedProduct` is a bare id string.
  final String? linkedProductRef;

  const ApiTrendingVideo({
    this.videoKey = '',
    this.linkedProduct,
    this.linkedProductRef,
  });

  factory ApiTrendingVideo.fromJson(Map<String, dynamic> j) {
    final lp = j['linkedProduct'];
    return ApiTrendingVideo(
      videoKey: _str(j['videoKey']),
      linkedProduct: lp is Map
          ? ApiProductSummary.fromJson(Map<String, dynamic>.from(lp))
          : null,
      linkedProductRef: lp is Map ? null : _strOrNull(lp),
    );
  }
}

List<ApiTrendingVideo> trendingVideosFromResponse(dynamic json) => [
  for (final e in dataList(json))
    if (e is Map) ApiTrendingVideo.fromJson(Map<String, dynamic>.from(e)),
];

// ---------------------------------------------------------------------------
// Support — GET /get-support-ticket-thread/:id → data.thread[].imageKeys[]
// ---------------------------------------------------------------------------

/// Image keys per thread message, in order (empty list = no attachments).
///
/// `GET /get-support-tickets` image fields are inferred in the spec and are
/// intentionally NOT parsed until confirmed against a real response.
List<List<String>> supportThreadImagesFromResponse(dynamic json) => [
  for (final m in _list(_map(_map(json)['data'])['thread']))
    _strList(_map(m)['imageKeys']),
];
