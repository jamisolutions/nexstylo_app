import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/utils/date_formatter.dart';
import '../data/mock_reviews.dart';
import '../models/product_model.dart';
import '../models/product_variant_model.dart';
import '../services/product_api.dart';

/// Overall rating figures for the reviews header.
class ReviewSummary {
  final double average;
  final int total;

  /// Percentages for 5..1 stars (index 0 = 5 stars).
  final List<int> percents;

  const ReviewSummary({
    required this.average,
    required this.total,
    required this.percents,
  });

  int percentFor(int star) => percents[5 - star];
}

/// Shared review state.
///
/// * Demo mode (default, used by tests): the customer's own reviews are kept
///   locally and sample reviews come from `mock_reviews.dart`.
/// * [remote] mode: reviews are read from `GET get-comments/:id` and written
///   with `create-comment` / `update-comment/:id` / `delete-comment/:id`. The
///   backend stores only stars, a title and text (no photos, fit,
///   recommendation or "helpful" votes) and only accepts a review from a
///   customer whose order was delivered at least 7 days ago.
class ReviewProvider extends ChangeNotifier {
  ReviewProvider({this.remote = false, ApiClient? api}) : _api = api;

  final bool remote;
  final ApiClient? _api;

  /// The signed-in customer's username; reviews with this author are "mine".
  String? username;

  final Map<String, ProductReviews> _remote = {};

  /// Fetches the latest reviews of [p] (remote mode, API products only).
  Future<void> loadFor(Product p) async {
    if (!remote || p.dbId.isEmpty) return;
    try {
      _remote[p.id] = await ProductApi.reviews(p.dbId, api: _api);
      notifyListeners();
    } on ApiException {
      // Keep whatever the product page already loaded.
    }
  }

  /// The customer's review of [p], if any (works in both modes).
  Review? myReviewFor(Product p) {
    if (!remote) return _mine[p.id];
    for (final r in reviewsFor(p)) {
      if (r.isMine) return r;
    }
    return null;
  }

  bool hasReviewedProduct(Product p) => myReviewFor(p) != null;

  static const _reviewsKey = 'nexstylo_user_reviews_v1';
  static const _helpfulKey = 'nexstylo_helpful_votes_v1';

  static const int maxTitle = 60;
  static const int maxText = 500;
  static const int minText = 20;
  static const int maxPhotos = 5;

  /// productId → the customer's review.
  final Map<String, Review> _mine = {};
  final Set<String> _helpful = {};

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_reviewsKey);
    _mine.clear();
    if (raw != null) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        map.forEach((k, v) {
          _mine[k] = Review.fromJson(v as Map<String, dynamic>);
        });
      } catch (_) {
        // Corrupt data: start fresh rather than crash.
      }
    }
    _helpful
      ..clear()
      ..addAll(prefs.getStringList(_helpfulKey) ?? const []);
    notifyListeners();
  }

  Review? myReview(String productId) => _mine[productId];
  bool hasReviewed(String productId) => _mine.containsKey(productId);

  /// The customer's review (if any) first, then the sample reviews.
  List<Review> reviewsFor(Product p) {
    if (!remote) return [?_mine[p.id], ...sampleReviewsFor(p)];
    final list = _remote[p.id]?.reviews ?? p.reviews;
    return [
      for (final r in list)
        username != null && r.author == username ? r.asMine() : r,
    ];
  }

  bool isHelpful(String reviewId) => _helpful.contains(reviewId);

  int helpfulCount(Review r) => r.helpfulCount + (isHelpful(r.id) ? 1 : 0);

  /// One vote per review: tapping again removes it.
  void toggleHelpful(String reviewId) {
    if (!_helpful.add(reviewId)) _helpful.remove(reviewId);
    _persistHelpful();
    notifyListeners();
  }

  /// Validates a draft; returns field → message for every problem.
  static Map<String, String> validate({
    required int rating,
    required String title,
    required String text,
    required int photoCount,
  }) {
    final errors = <String, String>{};
    if (rating < 1 || rating > 5) errors['rating'] = 'Please tap to rate';
    final t = title.trim();
    if (t.isEmpty) {
      errors['title'] = 'Add a review title';
    } else if (t.length > maxTitle) {
      errors['title'] = 'Title can be up to $maxTitle characters';
    }
    final d = text.trim();
    if (d.isEmpty) {
      errors['text'] = 'Tell us about your experience';
    } else if (d.length < minText) {
      errors['text'] = 'Please write at least $minText characters';
    } else if (d.length > maxText) {
      errors['text'] = 'Review can be up to $maxText characters';
    }
    if (photoCount > maxPhotos) {
      errors['photos'] = 'You can add up to $maxPhotos photos';
    }
    return errors;
  }

  /// Saves the customer's review for [product]. Submitting again replaces
  /// the earlier review instead of adding a duplicate. Returns validation
  /// errors (empty on success).
  Map<String, String> submit({
    required Product product,
    required String author,
    required int rating,
    required String title,
    required String text,
    List<String> photos = const [],
    bool? recommend,
    String? fit,
    DateTime? now,
  }) {
    final errors = validate(
      rating: rating,
      title: title,
      text: text,
      photoCount: photos.length,
    );
    if (errors.isNotEmpty) return errors;
    final on = now ?? DateTime.now();
    _mine[product.id] = Review(
      id: 'mine_${product.id}',
      author: author,
      rating: rating,
      date: DateFormatter.dMonY(on),
      postedOn: on,
      title: title.trim(),
      text: text.trim(),
      photos: List.unmodifiable(photos),
      recommend: recommend,
      fit: fit,
      verified: true,
      isMine: true,
    );
    _persistReviews();
    notifyListeners();
    return const {};
  }

  void deleteMine(String productId) {
    if (_mine.remove(productId) != null) {
      _persistReviews();
      notifyListeners();
    }
  }

  /// Creates or edits the customer's review through the backend. Returns
  /// field errors; a server rejection (e.g. "only after 7 days of delivery")
  /// comes back under the `form` key.
  Future<Map<String, String>> submitRemote({
    required Product product,
    required int rating,
    required String title,
    required String text,
  }) async {
    final errors = validate(
      rating: rating,
      title: title,
      text: text,
      photoCount: 0,
    );
    if (errors.isNotEmpty) return errors;
    final api = _api ?? ApiClient.instance;
    final body = {
      'reviewTitle': title.trim(),
      'reviewText': text.trim(),
      'stars': rating,
    };
    try {
      final mine = myReviewFor(product);
      if (mine != null) {
        await api.post('update-comment/${mine.id}', body: body);
      } else {
        await api.post(
          'create-comment',
          body: {'product_id': product.dbId, ...body},
        );
      }
    } on ApiException catch (e) {
      return {'form': e.message};
    }
    await loadFor(product);
    return const {};
  }

  /// Deletes the customer's review (backend `DELETE delete-comment/:id` in
  /// remote mode). Returns an error message, or null on success.
  Future<String?> deleteMyReview(Product product) async {
    if (!remote) {
      deleteMine(product.id);
      return null;
    }
    final mine = myReviewFor(product);
    if (mine == null) return null;
    try {
      await (_api ?? ApiClient.instance).delete('delete-comment/${mine.id}');
    } on ApiException catch (e) {
      return e.message;
    }
    await loadFor(product);
    return null;
  }

  /// Catalogue rating/count blended with the customer's own review.
  ReviewSummary summary(Product p) {
    final loaded = remote ? _remote[p.id] : null;
    if (loaded != null) {
      return ReviewSummary(
        average: loaded.average,
        total: loaded.reviews.length,
        percents: [
          for (final s in [5, 4, 3, 2, 1]) loaded.distribution.percentFor(s),
        ],
      );
    }
    final base = p.reviewCount;
    final dist = p.ratingDistribution;
    final counts = [
      for (final star in [5, 4, 3, 2, 1]) dist.percentFor(star) * base / 100,
    ];
    final mine = _mine[p.id];
    if (mine == null) {
      return ReviewSummary(
        average: p.rating,
        total: base,
        percents: [
          for (final s in [5, 4, 3, 2, 1]) dist.percentFor(s),
        ],
      );
    }
    final total = base + 1;
    counts[5 - mine.rating] += 1;
    return ReviewSummary(
      average: (p.rating * base + mine.rating) / total,
      total: total,
      percents: [for (final c in counts) (c * 100 / total).round()],
    );
  }

  Future<void> _persistReviews() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _reviewsKey,
      jsonEncode({for (final e in _mine.entries) e.key: e.value.toJson()}),
    );
  }

  Future<void> _persistHelpful() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_helpfulKey, _helpful.toList());
  }
}
