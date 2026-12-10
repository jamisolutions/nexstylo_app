import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/mock_reviews.dart';
import '../../models/product_model.dart';
import '../../models/product_variant_model.dart';
import '../../providers/review_provider.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/product/listing_product_card.dart';
import '../../widgets/product/product_summary_card.dart';

enum ReviewSort { latest, oldest, helpful, highest, lowest }

extension ReviewSortX on ReviewSort {
  String get label => switch (this) {
    ReviewSort.latest => 'Latest',
    ReviewSort.oldest => 'Oldest',
    ReviewSort.helpful => 'Most Helpful',
    ReviewSort.highest => 'Highest Rated',
    ReviewSort.lowest => 'Lowest Rated',
  };
}

/// Screen 20 — Product Reviews (reference 20.png).
class ProductReviewsScreen extends StatefulWidget {
  final Product product;
  const ProductReviewsScreen({super.key, required this.product});

  @override
  State<ProductReviewsScreen> createState() => _ProductReviewsScreenState();
}

class _ProductReviewsScreenState extends State<ProductReviewsScreen> {
  bool _withPhotos = false;
  ReviewSort _sort = ReviewSort.helpful;

  Product get product => widget.product;

  @override
  void initState() {
    super.initState();
    context.read<ReviewProvider>().loadFor(product);
  }

  List<Review> _visible(ReviewProvider rp) {
    final list = rp
        .reviewsFor(product)
        .where((r) => !_withPhotos || r.hasPhotos)
        .toList();
    final epoch = DateTime(2000);
    int byDate(Review a, Review b) =>
        (b.postedOn ?? epoch).compareTo(a.postedOn ?? epoch);
    switch (_sort) {
      case ReviewSort.latest:
        list.sort(byDate);
      case ReviewSort.oldest:
        list.sort((a, b) => byDate(b, a));
      case ReviewSort.helpful:
        list.sort((a, b) {
          final c = rp.helpfulCount(b).compareTo(rp.helpfulCount(a));
          return c != 0 ? c : byDate(a, b);
        });
      case ReviewSort.highest:
        list.sort((a, b) {
          final c = b.rating.compareTo(a.rating);
          return c != 0 ? c : byDate(a, b);
        });
      case ReviewSort.lowest:
        list.sort((a, b) {
          final c = a.rating.compareTo(b.rating);
          return c != 0 ? c : byDate(a, b);
        });
    }
    return list;
  }

  Future<void> _write() async {
    final posted = await Navigator.pushNamed(
      context,
      AppRoutes.writeReview,
      arguments: product,
    );
    if (posted == true && mounted) {
      setState(() {
        _withPhotos = false;
        _sort = ReviewSort.latest; // show the new review on top
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Thank you! Your review has been posted.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rp = context.watch<ReviewProvider>();
    final all = rp.reviewsFor(product);
    final withPhotos = all.where((r) => r.hasPhotos).length;
    final visible = _visible(rp);
    final summary = rp.summary(product);
    // Customer photos: strip first, then every review photo (deduplicated).
    final strip = <String>{
      ...reviewPhotoStripFor(product),
      for (final r in all) ...r.photos,
    }.toList();
    final mine = rp.hasReviewedProduct(product);

    return Scaffold(
      appBar: NexstyloAppBar(
        showBack: true,
        showSearch: true,
        showBag: true,
        onSearch: () => Navigator.pushNamed(context, AppRoutes.search),
      ),
      bottomNavigationBar: NexstyloBottomNavigation.tabs(context),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.screenPadding,
          14,
          AppSizes.screenPadding,
          24,
        ),
        children: [
          ProductSummaryCard(
            product: product,
            filled: false,
            onTap: () => Navigator.maybePop(context),
          ),
          const Divider(height: 28),
          Row(
            children: [
              const Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Product Reviews',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _write,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(mine ? 'Edit Your Review' : 'Write a Review'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SummaryCard(summary: summary),
          const SizedBox(height: 14),
          if (strip.isNotEmpty) _PhotoStrip(photos: strip),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _Pill(
                  label: 'All Reviews (${compactCount(all.length)})',
                  selected: !_withPhotos,
                  onTap: () => setState(() => _withPhotos = false),
                ),
                const SizedBox(width: 8),
                _Pill(
                  label: 'With Photos ($withPhotos)',
                  selected: _withPhotos,
                  onTap: () => setState(() => _withPhotos = true),
                ),
                const SizedBox(width: 8),
                _SortPill(
                  options: const [ReviewSort.latest, ReviewSort.oldest],
                  current: _sort,
                  onSelected: (s) => setState(() => _sort = s),
                ),
                const SizedBox(width: 8),
                _SortPill(
                  options: const [
                    ReviewSort.helpful,
                    ReviewSort.highest,
                    ReviewSort.lowest,
                  ],
                  current: _sort,
                  onSelected: (s) => setState(() => _sort = s),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (visible.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'No reviews with photos yet.',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
              ),
            ),
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            _ReviewTile(review: visible[i], product: product, onEdit: _write),
          ],
          const SizedBox(height: 12),
          Text(
            'Showing ${visible.length} sample review'
            '${visible.length == 1 ? '' : 's'} of '
            '${CurrencyFormatter.plain(summary.total * 100)} · demo data',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final ReviewSummary summary;
  const _SummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final box = BoxDecoration(
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(12),
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: box.copyWith(color: AppColors.lightGrey),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    summary.average.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  StarRow(rating: summary.average, size: 20),
                  const SizedBox(height: 8),
                  Text(
                    'Based on ${CurrencyFormatter.plain(summary.total * 100)} '
                    'reviews',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: box,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final s in [5, 4, 3, 2, 1])
                    _bar(s, summary.percentFor(s)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar(int star, int pct) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Semantics(
      label: '$star star: $pct percent',
      excludeSemantics: true,
      child: Row(
        children: [
          SizedBox(
            width: 12,
            child: Text('$star', style: const TextStyle(fontSize: 12.5)),
          ),
          Icon(
            Icons.star_rounded,
            size: 13,
            color: star >= 3 ? AppColors.primaryText : AppColors.ratingYellow,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct / 100,
                minHeight: 7,
                backgroundColor: AppColors.lightGrey,
                valueColor: const AlwaysStoppedAnimation(AppColors.discountRed),
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: Text(
              '$pct%',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.secondaryText,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Five stars with half-star support.
class StarRow extends StatelessWidget {
  final double rating;
  final double size;
  const StarRow({super.key, required this.rating, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${rating.toStringAsFixed(1)} out of 5 stars',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(5, (i) {
          final full = rating >= i + 0.75;
          final half = !full && rating >= i + 0.25;
          return Icon(
            full
                ? Icons.star_rounded
                : (half ? Icons.star_half_rounded : Icons.star_rounded),
            size: size,
            color: full || half ? AppColors.ratingYellow : AppColors.border,
          );
        }),
      ),
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  final List<String> photos;
  const _PhotoStrip({required this.photos});

  @override
  Widget build(BuildContext context) {
    const shown = 5;
    final extra = photos.length - shown;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 8.0;
        final w = (box.maxWidth - gap * 5) / 6;
        return Row(
          children: [
            for (var i = 0; i < photos.length && i < shown; i++) ...[
              if (i > 0) const SizedBox(width: gap),
              GestureDetector(
                onTap: () => showReviewPhotos(context, photos, initial: i),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: w,
                    height: w * 0.92,
                    child: ReviewPhoto(path: photos[i]),
                  ),
                ),
              ),
            ],
            if (extra > 0) ...[
              const SizedBox(width: gap),
              GestureDetector(
                onTap: () => showReviewPhotos(context, photos, initial: shown),
                child: Container(
                  width: w,
                  height: w * 0.92,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.lightGrey,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '+$extra\nPhotos',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.white : AppColors.primaryText;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primaryBlack : AppColors.lightGrey,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: TextStyle(fontSize: 14, color: fg)),
                if (trailing != null) ...[
                  const SizedBox(width: 6),
                  IconTheme(
                    data: IconThemeData(color: fg, size: 20),
                    child: trailing!,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A sort pill with a dropdown of related orders (e.g. Latest / Oldest).
class _SortPill extends StatelessWidget {
  final List<ReviewSort> options;
  final ReviewSort current;
  final ValueChanged<ReviewSort> onSelected;
  const _SortPill({
    required this.options,
    required this.current,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final active = options.contains(current);
    final label = active ? current.label : options.first.label;
    return PopupMenuButton<ReviewSort>(
      tooltip: 'Sort reviews',
      onSelected: onSelected,
      position: PopupMenuPosition.under,
      itemBuilder: (_) => [
        for (final o in options)
          CheckedPopupMenuItem(
            value: o,
            checked: o == current,
            child: Text(o.label),
          ),
      ],
      child: IgnorePointer(
        child: _Pill(
          label: label,
          selected: active,
          onTap: () {},
          trailing: const Icon(Icons.keyboard_arrow_down_rounded),
        ),
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final Review review;
  final Product product;
  final VoidCallback onEdit;
  const _ReviewTile({
    required this.review,
    required this.product,
    required this.onEdit,
  });

  void _options(BuildContext context, String action) {
    final rp = context.read<ReviewProvider>();
    void snack(String m) => ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
    switch (action) {
      case 'edit':
        onEdit();
      case 'delete':
        AppDialogs.confirm(
          context,
          title: 'Delete your review?',
          message: 'This removes your review from this product.',
          confirmLabel: 'Delete',
          destructive: true,
        ).then((ok) async {
          if (!ok) return;
          final error = await rp.deleteMyReview(product);
          snack(error ?? 'Your review was deleted');
        });
      case 'copy':
        Clipboard.setData(
          ClipboardData(text: '${review.title}\n${review.text}'),
        );
        snack('Review copied');
      case 'report':
        snack('Thanks for letting us know. (Demo — no report is sent.)');
    }
  }

  @override
  Widget build(BuildContext context) {
    final rp = context.watch<ReviewProvider>();
    final voted = rp.isHelpful(review.id);
    final initial = review.author.trim().isEmpty
        ? '?'
        : review.author.trim()[0].toUpperCase();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: review.isMine
                ? AppColors.lightPink
                : AppColors.lightGrey,
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryText,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        review.isMine
                            ? '${review.author} (You)'
                            : review.author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (review.verified) ...[
                      const SizedBox(width: 8),
                      const _VerifiedBadge(),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    StarRow(rating: review.rating.toDouble(), size: 18),
                    const Spacer(),
                    Text(
                      review.date,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
                if (review.title.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    review.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  review.text,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: AppColors.secondaryText,
                  ),
                ),
                if (review.fit != null || review.recommend != null) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (review.fit != null) _tag('Fit: ${review.fit}'),
                      if (review.recommend == true)
                        _tag('Recommends this product'),
                      if (review.recommend == false) _tag('Doesn\'t recommend'),
                    ],
                  ),
                ],
                if (review.hasPhotos) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 84,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: review.photos.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) => GestureDetector(
                        onTap: () => showReviewPhotos(
                          context,
                          review.photos,
                          initial: i,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 88,
                            child: ReviewPhoto(path: review.photos[i]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (!rp.remote)
                      TextButton.icon(
                        onPressed: review.isMine
                            ? null
                            : () => rp.toggleHelpful(review.id),
                        icon: Icon(
                          voted
                              ? Icons.thumb_up_alt_rounded
                              : Icons.thumb_up_alt_outlined,
                          size: 18,
                        ),
                        label: Text('Helpful (${rp.helpfulCount(review)})'),
                        style: TextButton.styleFrom(
                          foregroundColor: voted
                              ? AppColors.discountRed
                              : AppColors.secondaryText,
                          textStyle: const TextStyle(fontSize: 13),
                        ),
                      ),
                    PopupMenuButton<String>(
                      tooltip: 'Review options',
                      icon: const Icon(Icons.more_horiz_rounded),
                      onSelected: (a) => _options(context, a),
                      itemBuilder: (_) => review.isMine
                          ? const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ]
                          : const [
                              PopupMenuItem(
                                value: 'copy',
                                child: Text('Copy review'),
                              ),
                              PopupMenuItem(
                                value: 'report',
                                child: Text('Report review'),
                              ),
                            ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tag(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.lightGrey,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(text, style: const TextStyle(fontSize: 11.5)),
  );
}

class _VerifiedBadge extends StatelessWidget {
  const _VerifiedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.lightPink,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_rounded, size: 13, color: AppColors.discountRed),
          SizedBox(width: 4),
          Text(
            'Verified Buyer',
            style: TextStyle(fontSize: 11.5, color: AppColors.discountRed),
          ),
        ],
      ),
    );
  }
}
