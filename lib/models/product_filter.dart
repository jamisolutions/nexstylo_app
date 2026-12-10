import 'package:flutter/material.dart';
import 'product_model.dart';

/// Sort orders offered by the Filters & Sort sheet (reference 16.png).
enum ListingSort {
  relevance,
  priceLowHigh,
  priceHighLow,
  newest,
  rating,
  popularity,
}

extension ListingSortX on ListingSort {
  String get label {
    switch (this) {
      case ListingSort.relevance:
        return 'Relevance';
      case ListingSort.priceLowHigh:
        return 'Price: Low to High';
      case ListingSort.priceHighLow:
        return 'Price: High to Low';
      case ListingSort.newest:
        return 'Newest First';
      case ListingSort.rating:
        return 'Customer Rating';
      case ListingSort.popularity:
        return 'Popularity';
    }
  }

  String get description {
    switch (this) {
      case ListingSort.relevance:
        return 'Shows the most relevant results';
      case ListingSort.priceLowHigh:
        return 'Lowest price first';
      case ListingSort.priceHighLow:
        return 'Highest price first';
      case ListingSort.newest:
        return 'Latest arrivals';
      case ListingSort.rating:
        return 'Highest rated';
      case ListingSort.popularity:
        return 'Most popular items';
    }
  }
}

/// A filter colour family with its swatch.
class FilterColor {
  final String name;
  final Color color;
  const FilterColor(this.name, this.color);
}

/// Option lists for the Filters & Sort sheet.
class FilterOptions {
  FilterOptions._();

  /// Primary category chips (always visible).
  static const List<String> categories = [
    'T-shirts',
    'Shirts',
    'Jeans',
    'Dresses',
    'Kurtis',
    'Jackets',
    'Shorts',
    'Tracksuits',
    'Innerwear',
  ];

  /// Revealed by "View All" in the Category section.
  static const List<String> moreCategories = [
    'Tops',
    'Trousers',
    'Footwear',
    'Bags',
    'Accessories',
  ];

  static const List<String> genders = ['Men', 'Women', 'Kids', 'Unisex'];
  static const List<String> sizes = ['XS', 'S', 'M', 'L', 'XL', 'XXL', '3XL'];

  static const List<FilterColor> colors = [
    FilterColor('Black', Color(0xFF111111)),
    FilterColor('White', Color(0xFFFFFFFF)),
    FilterColor('Grey', Color(0xFF7B7D82)),
    FilterColor('Navy', Color(0xFF1F2F5C)),
    FilterColor('Pink', Color(0xFFF5A3C0)),
    FilterColor('Purple', Color(0xFFCB9BF0)),
    FilterColor('Green', Color(0xFF167C3A)),
    FilterColor('Red', Color(0xFFE5302F)),
    FilterColor('Multicolor', Color(0x00000000)),
  ];

  /// Minimum discount choices (percent).
  static const List<int> discounts = [10, 20, 30, 40];

  /// Minimum rating choices.
  static const List<double> ratings = [4.5, 4.0, 3.5];

  static const int minPrice = 0; // rupees
  static const int maxPrice = 5000; // rupees — the top of the slider = no cap

  /// Style chips on the T-shirts category screen (reference 17.png).
  static const List<String> tshirtStyles = [
    'All',
    'Solid',
    'Graphic',
    'Printed',
    'Oversized',
    'Polo',
    'Full Sleeve',
  ];
}

/// Maps a product colour name (e.g. 'Olive Green') to a filter family.
String? colorFamilyOf(String colorName) {
  final n = colorName.toLowerCase();
  if (n.contains('multi') || n.contains('floral')) return 'Multicolor';
  if (n.contains('black')) return 'Black';
  if (n.contains('white')) return 'White';
  if (n.contains('grey') || n.contains('gray')) return 'Grey';
  if (n.contains('navy')) return 'Navy';
  if (n.contains('pink')) return 'Pink';
  if (n.contains('purple') || n.contains('lavender')) return 'Purple';
  if (n.contains('green') || n.contains('olive') || n.contains('sage')) {
    return 'Green';
  }
  if (n.contains('red') || n.contains('maroon')) return 'Red';
  return null;
}

/// Immutable filter + sort selection shared by the search results and
/// category listing screens. `Apply Filters` swaps in a new instance, so a
/// cancelled sheet never leaks pending changes.
@immutable
class ProductFilter {
  final ListingSort sort;
  final Set<String> categories;
  final Set<String> genders;
  final Set<String> sizes;
  final Set<String> colors;
  final Set<String> brands;
  final int minPrice; // rupees
  final int maxPrice; // rupees; [FilterOptions.maxPrice] = no upper limit
  final int minDiscount; // percent, 0 = any
  final double minRating; // 0 = any
  final bool inStockOnly;

  const ProductFilter({
    this.sort = ListingSort.relevance,
    this.categories = const {},
    this.genders = const {},
    this.sizes = const {},
    this.colors = const {},
    this.brands = const {},
    this.minPrice = FilterOptions.minPrice,
    this.maxPrice = FilterOptions.maxPrice,
    this.minDiscount = 0,
    this.minRating = 0,
    this.inStockOnly = false,
  });

  bool get hasPriceFilter =>
      minPrice > FilterOptions.minPrice || maxPrice < FilterOptions.maxPrice;

  /// Number of active filter groups (sort excluded) — shown on Filter.
  int get activeCount =>
      (categories.isNotEmpty ? 1 : 0) +
      (genders.isNotEmpty ? 1 : 0) +
      (sizes.isNotEmpty ? 1 : 0) +
      (colors.isNotEmpty ? 1 : 0) +
      (brands.isNotEmpty ? 1 : 0) +
      (hasPriceFilter ? 1 : 0) +
      (minDiscount > 0 ? 1 : 0) +
      (minRating > 0 ? 1 : 0) +
      (inStockOnly ? 1 : 0);

  bool get isSorted => sort != ListingSort.relevance;

  ProductFilter copyWith({
    ListingSort? sort,
    Set<String>? categories,
    Set<String>? genders,
    Set<String>? sizes,
    Set<String>? colors,
    Set<String>? brands,
    int? minPrice,
    int? maxPrice,
    int? minDiscount,
    double? minRating,
    bool? inStockOnly,
  }) {
    return ProductFilter(
      sort: sort ?? this.sort,
      categories: categories ?? this.categories,
      genders: genders ?? this.genders,
      sizes: sizes ?? this.sizes,
      colors: colors ?? this.colors,
      brands: brands ?? this.brands,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      minDiscount: minDiscount ?? this.minDiscount,
      minRating: minRating ?? this.minRating,
      inStockOnly: inStockOnly ?? this.inStockOnly,
    );
  }

  /// Whether [p] passes every filter. [ignoreGender] lets the gender chip
  /// row compute its per-gender counts.
  bool matches(Product p, {bool ignoreGender = false}) {
    if (categories.isNotEmpty && !categories.contains(p.type)) return false;
    if (!ignoreGender && genders.isNotEmpty && !genders.contains(p.gender)) {
      return false;
    }
    // Listing cards from the backend carry no sizes; the screen resolves the
    // size filter with `GET search?sizes=` instead (see idsWithSizes).
    if (sizes.isNotEmpty &&
        p.sizes.isNotEmpty &&
        !p.sizes.any(sizes.contains)) {
      return false;
    }
    // Listing cards from the backend carry no colours either; the category
    // screen asks `get-product-on-filters` (see idsForFilter).
    if (colors.isNotEmpty &&
        p.colors.isNotEmpty &&
        !p.colors.any((c) => colors.contains(colorFamilyOf(c.name)))) {
      return false;
    }
    if (brands.isNotEmpty && !brands.contains(p.brand)) return false;
    final rupees = p.priceP / 100;
    if (rupees < minPrice) return false;
    if (maxPrice < FilterOptions.maxPrice && rupees > maxPrice) return false;
    if (minDiscount > 0 && p.discountPercent < minDiscount) return false;
    if (minRating > 0 && p.rating < minRating) return false;
    if (inStockOnly && !p.inStock) return false;
    return true;
  }

  /// Returns [products] (already in relevance order) sorted by [sort].
  /// Sorting is stable so ties keep their relevance order.
  List<Product> sortProducts(List<Product> products) {
    final indexed = products.asMap().entries.toList();
    int byIndex(MapEntry<int, Product> a, MapEntry<int, Product> b) =>
        a.key.compareTo(b.key);
    int Function(MapEntry<int, Product>, MapEntry<int, Product>) cmp;
    switch (sort) {
      case ListingSort.relevance:
        return products;
      case ListingSort.priceLowHigh:
        cmp = (a, b) => a.value.priceP.compareTo(b.value.priceP);
        break;
      case ListingSort.priceHighLow:
        cmp = (a, b) => b.value.priceP.compareTo(a.value.priceP);
        break;
      case ListingSort.newest:
        cmp = (a, b) => b.value.arrivalRank.compareTo(a.value.arrivalRank);
        break;
      case ListingSort.rating:
        cmp = (a, b) {
          final r = b.value.rating.compareTo(a.value.rating);
          return r != 0
              ? r
              : b.value.reviewCount.compareTo(a.value.reviewCount);
        };
        break;
      case ListingSort.popularity:
        cmp = (a, b) {
          final m = b.value.monthlyBought.compareTo(a.value.monthlyBought);
          return m != 0
              ? m
              : b.value.reviewCount.compareTo(a.value.reviewCount);
        };
        break;
    }
    indexed.sort((a, b) {
      final c = cmp(a, b);
      return c != 0 ? c : byIndex(a, b);
    });
    return indexed.map((e) => e.value).toList();
  }

  /// Filters then sorts.
  List<Product> apply(Iterable<Product> products) =>
      sortProducts(products.where(matches).toList());
}
