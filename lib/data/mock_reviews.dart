import '../core/constants/app_assets.dart';
import '../core/utils/date_formatter.dart';
import '../models/product_model.dart';
import '../models/product_variant_model.dart';

/// Local sample reviews for the Product Reviews screen (reference 20.png).
/// The Solid Crew Neck T-Shirt carries the reference set; other products
/// get their catalogue reviews plus a few generic ones. Totals shown in the
/// rating summary come from the catalogue (`Product.reviewCount`).

Review _r(
  String id,
  String author,
  int rating,
  DateTime on,
  String title,
  String text, {
  List<String> photos = const [],
  int helpful = 0,
  bool verified = true,
  String? fit,
}) => Review(
  id: id,
  author: author,
  rating: rating,
  date: DateFormatter.dMonY(on),
  postedOn: on,
  title: title,
  text: text,
  photos: photos,
  helpfulCount: helpful,
  verified: verified,
  fit: fit,
);

final List<Review> _solidCrewReviews = [
  _r(
    'rv_sc_1',
    'Rahul Sharma',
    5,
    DateTime(2025, 8, 12),
    'Great quality and perfect fit!',
    'The fabric is really soft and comfortable. Fits perfectly and looks '
        'exactly like the pictures. Totally worth the price!',
    photos: const [
      AppAssets.reviewRahul1,
      AppAssets.reviewRahul2,
      AppAssets.reviewRahul3,
    ],
    helpful: 24,
    fit: 'True to Size',
  ),
  _r(
    'rv_sc_2',
    'Priya Mehta',
    4,
    DateTime(2025, 7, 28),
    'Nice T-Shirt',
    'Good quality and comfortable for everyday wear. Slightly loose fit but '
        'still looks good.',
    photos: const [AppAssets.reviewPriya1, AppAssets.reviewPriya2],
    helpful: 18,
    fit: 'Runs Large',
  ),
  _r(
    'rv_sc_3',
    'Amit Verma',
    5,
    DateTime(2025, 7, 15),
    'Value for money',
    'Nice fabric, good stitching and perfect for casual wear. Will buy more '
        'colors!',
    helpful: 12,
  ),
  _r(
    'rv_sc_4',
    'Sneha Iyer',
    5,
    DateTime(2025, 8, 3),
    'Bought it for my brother',
    'He loved it. The black stays black even after several washes.',
    photos: [AppAssets.solidCrewReviewStrip[0]],
    helpful: 9,
  ),
  _r(
    'rv_sc_5',
    'Karthik R.',
    3,
    DateTime(2025, 6, 30),
    'Decent but runs a little long',
    'Material is good. Length is a bit more than I expected, so I tuck it in '
        'for office.',
    helpful: 4,
    fit: 'Runs Large',
  ),
  _r(
    'rv_sc_6',
    'Arjun Nair',
    4,
    DateTime(2025, 8, 20),
    'Comfortable everyday tee',
    'Soft, breathable and holds shape well. Would love a slimmer fit option.',
    photos: [AppAssets.solidCrewReviewStrip[3]],
    helpful: 7,
    verified: false,
  ),
];

/// Generic templates used for products without a dedicated review set.
const List<(String, int, String, String)> _generic = [
  (
    'Neha K.',
    5,
    'Loved it!',
    'Exactly as described. Quality is premium and delivery was quick.',
  ),
  (
    'Vikram S.',
    4,
    'Good buy',
    'Nice finish and comfortable. Colour is a shade lighter than the photo.',
  ),
  (
    'Ananya P.',
    4,
    'Worth the price',
    'Looks stylish and feels good. Packaging was neat too.',
  ),
];

/// Sample reviews for [p], newest first.
List<Review> sampleReviewsFor(Product p) {
  if (p.id == 'p_tee_solid_crew') return _solidCrewReviews;
  final base = DateTime(2025, 9, 1);
  final list = <Review>[];
  for (var i = 0; i < p.reviews.length; i++) {
    final r = p.reviews[i];
    final on = base.subtract(Duration(days: 9 * (i + 1)));
    list.add(
      _r(
        '${p.id}_r$i',
        r.author,
        r.rating,
        on,
        r.rating >= 5 ? 'Highly recommended' : 'Happy with the purchase',
        r.text,
        photos: i == 0 ? [p.images.first] : const [],
        helpful: 14 - i * 4,
        verified: r.verified,
      ),
    );
  }
  for (var i = 0; i < _generic.length; i++) {
    final g = _generic[i];
    list.add(
      _r(
        '${p.id}_g$i',
        g.$1,
        g.$2,
        base.subtract(Duration(days: 5 + 11 * i)),
        g.$3,
        g.$4,
        helpful: 6 - i * 2,
      ),
    );
  }
  return list;
}

/// Customer photo strip for the reviews header (reference 20.png).
List<String> reviewPhotoStripFor(Product p) => p.id == 'p_tee_solid_crew'
    ? AppAssets.solidCrewReviewStrip
    : <String>{
        for (final r in sampleReviewsFor(p)) ...r.photos,
        ...p.images,
      }.toList();
