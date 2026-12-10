import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/routes/app_routes.dart';
import '../../../models/product_model.dart';
import '../../../models/product_variant_model.dart';
import '../../../widgets/common/product_image.dart';
import '../../../widgets/common/section_header.dart';
import '../../../widgets/product/product_grid.dart';

/// Expandable product information sections + feature highlights.
class ProductInfoSections extends StatelessWidget {
  final Product product;
  const ProductInfoSections({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final sections = product.infoSections;
    return Column(
      children: [
        _Expandable(
          title: 'Product Details',
          initiallyExpanded: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sections['Product Details'] ?? product.description,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.secondaryText,
                ),
              ),
              if (product.features.isNotEmpty) ...[
                const SizedBox(height: 16),
                _FeatureRow(features: product.features),
              ],
            ],
          ),
        ),
        for (final entry in sections.entries)
          if (entry.key != 'Product Details')
            _Expandable(
              title: entry.key,
              child: Text(
                entry.value,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.secondaryText,
                ),
              ),
            ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final List<ProductFeature> features;
  const _FeatureRow({required this.features});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: features.map((f) {
        return Expanded(
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: AppColors.lightGrey,
                  shape: BoxShape.circle,
                ),
                child: Icon(f.icon, size: 24, color: AppColors.primaryText),
              ),
              const SizedBox(height: 8),
              Text(
                f.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _Expandable extends StatefulWidget {
  final String title;
  final Widget child;
  final bool initiallyExpanded;
  const _Expandable({
    required this.title,
    required this.child,
    this.initiallyExpanded = false,
  });

  @override
  State<_Expandable> createState() => _ExpandableState();
}

class _ExpandableState extends State<_Expandable> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: AppColors.secondaryText,
                ),
              ],
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: widget.child,
          ),
          crossFadeState: _expanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
        ),
        const Divider(height: 1),
      ],
    );
  }
}

/// Customer reviews block: overall rating, distribution bars, photos, a review.
class CustomerReviews extends StatelessWidget {
  final Product product;
  const CustomerReviews({super.key, required this.product});

  String _reviewLabel(int n) =>
      n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}K' : '$n';

  @override
  Widget build(BuildContext context) {
    final dist = product.ratingDistribution;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Customer Reviews',
          actionLabel: 'See all',
          onAction: () => Navigator.pushNamed(
            context,
            AppRoutes.productReviews,
            arguments: product,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${product.rating}',
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                _stars(product.rating),
                const SizedBox(height: 4),
                Text(
                  '(${_reviewLabel(product.reviewCount)} reviews)',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                children: [
                  5,
                  4,
                  3,
                  2,
                  1,
                ].map((s) => _distBar(s, dist.percentFor(s))).toList(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _reviewPhotos(),
        if (product.reviews.isNotEmpty) ...[
          const SizedBox(height: 16),
          _reviewTile(product.reviews.first),
        ],
      ],
    );
  }

  Widget _stars(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < rating.floor();
        final half = !filled && i < rating;
        return Icon(
          half
              ? Icons.star_half_rounded
              : (filled ? Icons.star_rounded : Icons.star_border_rounded),
          size: 18,
          color: AppColors.ratingYellow,
        );
      }),
    );
  }

  Widget _distBar(int star, int percent) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(
            '$star',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 2),
          const Icon(
            Icons.star_rounded,
            size: 12,
            color: AppColors.primaryText,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: percent / 100,
                minHeight: 6,
                backgroundColor: AppColors.lightGrey,
                valueColor: const AlwaysStoppedAnimation(
                  AppColors.primaryBlack,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 34,
            child: Text(
              '$percent%',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.secondaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reviewPhotos() {
    final imgs = product.images;
    return SizedBox(
      height: 70,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: imgs.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          if (i == imgs.length) {
            return Container(
              width: 70,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.lightGrey,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                '+ 120\nmore',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.secondaryText,
                ),
              ),
            );
          }
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 70,
              height: 70,
              child: ProductImage(assetPath: imgs[i]),
            ),
          );
        },
      ),
    );
  }

  Widget _reviewTile(Review review) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.lightGrey,
              child: Icon(
                Icons.person_rounded,
                size: 18,
                color: AppColors.secondaryText,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              review.author,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            if (review.verified) ...[
              const SizedBox(width: 8),
              const Icon(
                Icons.verified_rounded,
                size: 14,
                color: AppColors.successGreen,
              ),
              const SizedBox(width: 3),
              const Text(
                'Verified Purchase',
                style: TextStyle(fontSize: 11, color: AppColors.successGreen),
              ),
            ],
            const Spacer(),
            Text(
              review.date,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.secondaryText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(
            5,
            (i) => Icon(
              i < review.rating
                  ? Icons.star_rounded
                  : Icons.star_border_rounded,
              size: 15,
              color: AppColors.ratingYellow,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          review.text,
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.5,
            color: AppColors.primaryText,
          ),
        ),
      ],
    );
  }
}

/// "You May Also Like" recommendation grid.
class YouMayAlsoLike extends StatelessWidget {
  final List<Product> products;
  const YouMayAlsoLike({super.key, required this.products});

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: AppSizes.screenH,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'You May Also Like',
            actionLabel: 'See all',
            onAction: () {},
          ),
          const SizedBox(height: 14),
          ProductGrid(
            products: products,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
          ),
        ],
      ),
    );
  }
}
