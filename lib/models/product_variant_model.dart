import 'package:flutter/material.dart';

/// A selectable colour swatch for a product.
class ColorOption {
  final String name;
  final int argb;

  const ColorOption(this.name, this.argb);

  Color get color => Color(argb);
}

/// A product feature highlight shown as an icon + label row on the details page.
class ProductFeature {
  final IconData icon;
  final String label;

  const ProductFeature(this.icon, this.label);
}

/// A single customer review. The optional fields (id, title, photos,
/// helpful count, date, recommendation, fit) power the Product Reviews and
/// Write a Review screens; older call sites only pass the basics.
class Review {
  final String author;
  final int rating;
  final String date;
  final String text;
  final bool verified;

  final String id;
  final String title;

  /// Asset paths (sample reviews) or local file paths (user photos).
  final List<String> photos;
  final int helpfulCount;
  final DateTime? postedOn;
  final bool? recommend;

  /// 'Runs Small' / 'True to Size' / 'Runs Large'.
  final String? fit;

  /// Written by the signed-in demo customer on this device.
  final bool isMine;

  const Review({
    required this.author,
    required this.rating,
    required this.date,
    required this.text,
    this.verified = true,
    this.id = '',
    this.title = '',
    this.photos = const [],
    this.helpfulCount = 0,
    this.postedOn,
    this.recommend,
    this.fit,
    this.isMine = false,
  });

  bool get hasPhotos => photos.isNotEmpty;

  /// The same review flagged as written by the signed-in customer.
  Review asMine() => Review(
    author: author,
    rating: rating,
    date: date,
    text: text,
    verified: verified,
    id: id,
    title: title,
    photos: photos,
    helpfulCount: helpfulCount,
    postedOn: postedOn,
    recommend: recommend,
    fit: fit,
    isMine: true,
  );

  Map<String, dynamic> toJson() => {
    'author': author,
    'rating': rating,
    'date': date,
    'text': text,
    'verified': verified,
    'id': id,
    'title': title,
    'photos': photos,
    'helpfulCount': helpfulCount,
    'postedOn': postedOn?.toIso8601String(),
    'recommend': recommend,
    'fit': fit,
    'isMine': isMine,
  };

  factory Review.fromJson(Map<String, dynamic> j) => Review(
    author: j['author'] as String,
    rating: j['rating'] as int,
    date: j['date'] as String? ?? '',
    text: j['text'] as String,
    verified: j['verified'] as bool? ?? true,
    id: j['id'] as String? ?? '',
    title: j['title'] as String? ?? '',
    photos: (j['photos'] as List?)?.cast<String>() ?? const [],
    helpfulCount: j['helpfulCount'] as int? ?? 0,
    postedOn: j['postedOn'] == null
        ? null
        : DateTime.tryParse(j['postedOn'] as String),
    recommend: j['recommend'] as bool?,
    fit: j['fit'] as String?,
    isMine: j['isMine'] as bool? ?? false,
  );
}

/// Star rating distribution (percentages for 5..1 stars).
class RatingDistribution {
  final int five;
  final int four;
  final int three;
  final int two;
  final int one;

  const RatingDistribution({
    required this.five,
    required this.four,
    required this.three,
    required this.two,
    required this.one,
  });

  int percentFor(int star) {
    switch (star) {
      case 5:
        return five;
      case 4:
        return four;
      case 3:
        return three;
      case 2:
        return two;
      default:
        return one;
    }
  }
}
