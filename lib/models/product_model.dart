import 'coupon_model.dart';
import 'product_variant_model.dart';

/// Merchandising label shown on listing cards (search / category screens).
enum ProductLabel { none, bestseller, trending, newArrival, limitedStock }

extension ProductLabelX on ProductLabel {
  String get text {
    switch (this) {
      case ProductLabel.none:
        return '';
      case ProductLabel.bestseller:
        return 'Bestseller';
      case ProductLabel.trending:
        return 'Trending';
      case ProductLabel.newArrival:
        return 'New';
      case ProductLabel.limitedStock:
        return 'Limited Stock';
    }
  }
}

/// Core product model. All money fields are integer **paise**.
class Product {
  /// App-facing id: the backend `product_id` (SKU) for API products.
  final String id;

  /// Backend Mongo `_id` (needed for cart, favourites, reviews). Empty for
  /// bundled demo products.
  final String dbId;
  final String name;
  final String subtitle;
  final String brand;

  /// Categories this product matches for the shop filter chips
  /// (e.g. {Women, Topwear}). "All" always matches.
  final Set<String> categories;

  final int priceP; // selling price in paise
  final int mrpP; // original price in paise

  final List<String> images; // asset paths
  final List<ColorOption> colors;
  final List<String> sizes;

  /// Disabled variant combinations, encoded as "ColorName|Size".
  final Set<String> unavailableVariants;

  final double rating;
  final int reviewCount;
  final int monthlyBought; // 0 => hidden
  final bool bestseller;
  final bool inStock;

  final String description;
  final List<ProductFeature> features;

  /// Expandable info sections (Material & Care, Size & Fit, Shipping & Returns).
  final Map<String, String> infoSections;

  final List<Review> reviews;
  final RatingDistribution ratingDistribution;

  /// Product type used by the Filters & Sort "Category" section
  /// (e.g. 'T-shirts', 'Shirts', 'Jeans', 'Footwear').
  final String type;

  /// Style within a type, e.g. 'Solid', 'Graphic', 'Polo' for T-shirts.
  final String style;

  /// Explicit card label. [effectiveLabel] falls back to [bestseller].
  final ProductLabel label;

  /// Higher = newer arrival. Drives "Newest First".
  final int arrivalRank;

  /// Extra search keywords (e.g. 'casual', 'cotton').
  final List<String> tags;

  /// Backend `product_video_url` (S3 key), when the product has one.
  final String productVideo;

  /// Backend size-chart image (S3 key), when one is assigned.
  final String sizeChartImage;

  /// Backend coupons that apply to this product (`coupons` of the detail).
  final List<Coupon> offers;

  const Product({
    required this.id,
    this.dbId = '',
    required this.name,
    required this.subtitle,
    this.brand = 'NEXSTYLO',
    required this.categories,
    required this.priceP,
    required this.mrpP,
    required this.images,
    this.colors = const [],
    this.sizes = const [],
    this.unavailableVariants = const {},
    this.rating = 4.5,
    this.reviewCount = 0,
    this.monthlyBought = 0,
    this.bestseller = false,
    this.inStock = true,
    this.description = '',
    this.features = const [],
    this.infoSections = const {},
    this.reviews = const [],
    this.ratingDistribution = const RatingDistribution(
      five: 68,
      four: 20,
      three: 8,
      two: 3,
      one: 1,
    ),
    this.type = '',
    this.style = '',
    this.label = ProductLabel.none,
    this.arrivalRank = 0,
    this.tags = const [],
    this.productVideo = '',
    this.sizeChartImage = '',
    this.offers = const [],
  });

  Product copyWith({
    String? subtitle,
    List<String>? images,
    List<ColorOption>? colors,
    List<String>? sizes,
    Set<String>? unavailableVariants,
    double? rating,
    int? reviewCount,
    bool? inStock,
    String? description,
    Map<String, String>? infoSections,
    List<Review>? reviews,
    RatingDistribution? ratingDistribution,
    Set<String>? categories,
    List<String>? tags,
    String? productVideo,
    String? sizeChartImage,
    List<Coupon>? offers,
  }) => Product(
    id: id,
    dbId: dbId,
    name: name,
    subtitle: subtitle ?? this.subtitle,
    brand: brand,
    categories: categories ?? this.categories,
    priceP: priceP,
    mrpP: mrpP,
    images: images ?? this.images,
    colors: colors ?? this.colors,
    sizes: sizes ?? this.sizes,
    unavailableVariants: unavailableVariants ?? this.unavailableVariants,
    rating: rating ?? this.rating,
    reviewCount: reviewCount ?? this.reviewCount,
    monthlyBought: monthlyBought,
    bestseller: bestseller,
    inStock: inStock ?? this.inStock,
    description: description ?? this.description,
    features: features,
    infoSections: infoSections ?? this.infoSections,
    reviews: reviews ?? this.reviews,
    ratingDistribution: ratingDistribution ?? this.ratingDistribution,
    type: type,
    style: style,
    label: label,
    arrivalRank: arrivalRank,
    tags: tags ?? this.tags,
    productVideo: productVideo ?? this.productVideo,
    sizeChartImage: sizeChartImage ?? this.sizeChartImage,
    offers: offers ?? this.offers,
  );

  /// Men / Women / Kids / Unisex, derived from [categories].
  String get gender {
    if (categories.contains('Kids')) return 'Kids';
    final men = categories.contains('Men');
    final women = categories.contains('Women');
    if (men && women) return 'Unisex';
    if (men) return 'Men';
    if (women) return 'Women';
    return 'Unisex';
  }

  ProductLabel get effectiveLabel => label != ProductLabel.none
      ? label
      : (bestseller ? ProductLabel.bestseller : ProductLabel.none);

  /// "S - XXL" style size range ('' when there are no sizes).
  String get sizeRange {
    if (sizes.isEmpty) return '';
    if (sizes.length == 1) return sizes.first;
    return '${sizes.first} - ${sizes.last}';
  }

  int get discountPercent {
    if (mrpP <= 0 || priceP >= mrpP) return 0;
    return ((mrpP - priceP) * 100 / mrpP).round();
  }

  bool get hasDiscount => mrpP > priceP;

  bool isVariantAvailable(String color, String size) =>
      !unavailableVariants.contains('$color|$size');
}
