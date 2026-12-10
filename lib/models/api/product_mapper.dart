import '../product_model.dart';
import '../product_variant_model.dart';
import 'media_dtos.dart';

/// Maps a backend product card (`ApiProductSummary`) to the app's [Product].
///
/// The backend sends prices in rupees (decimals possible); the app stores
/// integer paise. Listing endpoints carry no colours / sizes / rating — those
/// arrive with the detail endpoint — so they stay empty here.
/// Backend colour fields are plain names ("Black", "Navy Blue") with no hex,
/// so common names map to a swatch and anything else to grey.
const Map<String, int> _swatches = {
  'black': 0xFF111111,
  'white': 0xFFFFFFFF,
  'red': 0xFFD32F2F,
  'navy': 0xFF1B2A49,
  'blue': 0xFF1E5AA8,
  'green': 0xFF2E7D32,
  'olive': 0xFF6B7A2F,
  'yellow': 0xFFF2C94C,
  'beige': 0xFFD9C3A0,
  'cream': 0xFFF3EAD3,
  'khaki': 0xFFB5A26B,
  'grey': 0xFF9E9E9E,
  'gray': 0xFF9E9E9E,
  'pink': 0xFFE8A0BF,
  'maroon': 0xFF7B1E2B,
  'brown': 0xFF6D4C41,
  'purple': 0xFF6A4C93,
  'orange': 0xFFF08A24,
  'teal': 0xFF1F8A8A,
};

int swatchFor(String name) {
  final n = name.toLowerCase();
  for (final e in _swatches.entries) {
    if (n.contains(e.key)) return e.value;
  }
  return 0xFFBDBDBD;
}

/// `color: ["Navy Blue"]` -> swatches.
List<ColorOption> colorOptionsFrom(dynamic names) => [
  for (final c in (names is List ? names : const []))
    if ('$c'.trim().isNotEmpty) ColorOption('$c'.trim(), swatchFor('$c')),
];

Product productFromApi(
  ApiProductSummary s, {
  Set<String> categories = const {},
}) {
  final sale = s.salePrice ?? s.regularPrice ?? 0;
  final mrp = s.regularPrice ?? sale;
  final gender = '${s.raw['gender'] ?? ''}';
  final genderTags = switch (gender) {
    'Male' => {'Men'},
    'Female' => {'Women'},
    _ => {'Men', 'Women'}, // Unisex
  };
  return Product(
    id: s.productId,
    dbId: s.dbId,
    name: s.name,
    subtitle: '',
    brand: '${s.raw['brand'] ?? ''}'.trim().isEmpty
        ? 'NEXSTYLO'
        : '${s.raw['brand']}'.trim(),
    categories: {...genderTags, ...categories},
    priceP: (sale * 100).round(),
    mrpP: (mrp * 100).round(),
    images: [if (s.mainimage.isNotEmpty) s.mainimage],
    inStock: s.inStock,
    colors: colorOptionsFrom(s.raw['color']),
    // The Filters sheet's Category section matches on [Product.type].
    type: categories.isEmpty ? '' : categories.first,
  );
}
