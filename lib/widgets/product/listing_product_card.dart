import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/product_model.dart';
import '../../models/product_variant_model.dart';
import '../../providers/wishlist_provider.dart';
import '../common/product_image.dart';
import 'add_to_cart_sheet.dart';

/// "1.2K" style review counts.
String compactCount(int n) {
  if (n < 1000) return '$n';
  final k = n / 1000;
  final text = k >= 10 ? k.toStringAsFixed(0) : k.toStringAsFixed(1);
  return '${text.endsWith('.0') ? text.substring(0, text.length - 2) : text}K';
}

void _openDetails(BuildContext context, Product product) =>
    Navigator.pushNamed(context, AppRoutes.productDetails, arguments: product);

/// Listing card used by Search Results (2 columns, reference 15.png) and the
/// category screen (3 columns, reference 17.png): label, wishlist heart,
/// colour dots, gender | colour | sizes, price + discount, rating and an
/// Add to Cart button. Wishlist and cart go through the shared providers.
class ListingProductCard extends StatelessWidget {
  final Product product;

  /// Smaller typography for the 3-column grid.
  final bool compact;
  final double imageAspectRatio;

  const ListingProductCard({
    super.key,
    required this.product,
    this.compact = false,
    this.imageAspectRatio = 1.24,
  });

  @override
  Widget build(BuildContext context) {
    final c = compact;
    final pad = c ? 7.0 : 12.0;
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(c ? 10 : 12),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetails(context, product),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: imageAspectRatio,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Container(
                      color: AppColors.lightGrey,
                      child: ProductImage(assetPath: product.images.first),
                    ),
                  ),
                  if (product.effectiveLabel != ProductLabel.none)
                    Positioned(
                      top: c ? 7 : 10,
                      left: c ? 7 : 10,
                      child: ProductLabelBadge(
                        label: product.effectiveLabel,
                        compact: c,
                      ),
                    ),
                  Positioned(
                    top: c ? 2 : 4,
                    right: c ? 2 : 4,
                    child: ListingHeart(product: product, size: c ? 20 : 24),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(pad, c ? 8 : 10, pad, pad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ColorDots(colors: product.colors, compact: c),
                    SizedBox(height: c ? 6 : 8),
                    Text(
                      product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: c ? 12.5 : 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: c ? 3 : 4),
                    ProductMetaLine(product: product, compact: c),
                    SizedBox(height: c ? 5 : 7),
                    ListingPrice(product: product, compact: c),
                    SizedBox(height: c ? 4 : 6),
                    RatingLine(product: product, compact: c),
                    SizedBox(height: c ? 8 : 10),
                    const Spacer(),
                    ListingAddToCartButton(product: product, compact: c),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// List-mode row for the category screen's list toggle.
class ListingProductTile extends StatelessWidget {
  final Product product;
  const ListingProductTile({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetails(context, product),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              height: 150,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Container(
                      color: AppColors.lightGrey,
                      child: ProductImage(assetPath: product.images.first),
                    ),
                  ),
                  if (product.effectiveLabel != ProductLabel.none)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: ProductLabelBadge(
                        label: product.effectiveLabel,
                        compact: true,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              product.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        ListingHeart(product: product, size: 22),
                      ],
                    ),
                    const SizedBox(height: 2),
                    ProductMetaLine(product: product),
                    const SizedBox(height: 6),
                    ColorDots(colors: product.colors, compact: true),
                    const SizedBox(height: 6),
                    ListingPrice(product: product),
                    const SizedBox(height: 4),
                    RatingLine(product: product),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ListingAddToCartButton(
                        product: product,
                        compact: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lays out [children] in rows of [columns] equal-height cells. Each row is
/// sized to its tallest card, so cards never overflow at any text scale.
class EqualHeightGrid extends StatelessWidget {
  final List<Widget> children;
  final int columns;
  final double spacing;
  final double runSpacing;

  const EqualHeightGrid({
    super.key,
    required this.children,
    required this.columns,
    this.spacing = 12,
    this.runSpacing = 12,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      final cells = <Widget>[];
      for (var j = 0; j < columns; j++) {
        if (j > 0) cells.add(SizedBox(width: spacing));
        final index = i + j;
        cells.add(
          Expanded(
            child: index < children.length
                ? children[index]
                : const SizedBox.shrink(),
          ),
        );
      }
      if (rows.isNotEmpty) rows.add(SizedBox(height: runSpacing));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cells,
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class ProductLabelBadge extends StatelessWidget {
  final ProductLabel label;
  final bool compact;
  const ProductLabelBadge({
    super.key,
    required this.label,
    this.compact = false,
  });

  Color get _color {
    switch (label) {
      case ProductLabel.newArrival:
        return AppColors.successGreen;
      case ProductLabel.limitedStock:
        return const Color(0xFFF0533A);
      default:
        return AppColors.discountRed;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: _color,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        compact ? label.text : label.text.toUpperCase(),
        style: TextStyle(
          color: AppColors.white,
          fontSize: compact ? 10 : 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: compact ? 0 : 0.3,
        ),
      ),
    );
  }
}

/// Plain heart wired to the shared wishlist.
class ListingHeart extends StatelessWidget {
  final Product product;
  final double size;
  const ListingHeart({super.key, required this.product, this.size = 24});

  @override
  Widget build(BuildContext context) {
    final liked = context.select<WishlistProvider, bool>(
      (w) => w.contains(product.id),
    );
    return Semantics(
      button: true,
      label: liked
          ? 'Remove ${product.name} from wishlist'
          : 'Add ${product.name} to wishlist',
      child: InkResponse(
        radius: size,
        onTap: () {
          context.read<WishlistProvider>().toggle(product);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                duration: const Duration(seconds: 2),
                content: Text(
                  liked
                      ? '${product.name} removed from wishlist'
                      : '${product.name} added to wishlist',
                ),
              ),
            );
        },
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: size,
            color: liked ? AppColors.discountRed : AppColors.primaryText,
          ),
        ),
      ),
    );
  }
}

class ColorDots extends StatelessWidget {
  final List<ColorOption> colors;
  final bool compact;
  final int maxDots;
  const ColorDots({
    super.key,
    required this.colors,
    this.compact = false,
    this.maxDots = 4,
  });

  @override
  Widget build(BuildContext context) {
    if (colors.isEmpty) return SizedBox(height: compact ? 13 : 16);
    final d = compact ? 13.0 : 16.0;
    final shown = colors.take(maxDots).toList();
    final extra = colors.length - shown.length;
    return SizedBox(
      height: d,
      child: Row(
        children: [
          for (final c in shown)
            Container(
              width: d,
              height: d,
              margin: EdgeInsets.only(right: compact ? 4 : 6),
              decoration: BoxDecoration(
                color: c.color,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
            ),
          if (extra > 0)
            Text(
              '+$extra',
              style: TextStyle(
                fontSize: compact ? 10.5 : 12,
                color: AppColors.secondaryText,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }
}

/// "Men | Black | S - XXL".
class ProductMetaLine extends StatelessWidget {
  final Product product;
  final bool compact;
  const ProductMetaLine({
    super.key,
    required this.product,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final parts = [
      product.gender,
      if (product.colors.isNotEmpty) product.colors.first.name,
      if (product.sizeRange.isNotEmpty) product.sizeRange,
    ];
    return Text(
      parts.join('  |  '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: compact ? 10.5 : 12.5,
        color: AppColors.secondaryText,
      ),
    );
  }
}

class ListingPrice extends StatelessWidget {
  final Product product;
  final bool compact;
  const ListingPrice({super.key, required this.product, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            CurrencyFormatter.fromPaise(product.priceP),
            style: TextStyle(
              fontSize: compact ? 14 : 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (product.hasDiscount) ...[
            SizedBox(width: compact ? 5 : 7),
            Text(
              CurrencyFormatter.fromPaise(product.mrpP),
              style: TextStyle(
                fontSize: compact ? 11 : 12.5,
                color: AppColors.secondaryText,
                decoration: TextDecoration.lineThrough,
                decorationColor: AppColors.secondaryText,
              ),
            ),
            SizedBox(width: compact ? 5 : 7),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 5 : 7,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: AppColors.lightPink,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${product.discountPercent}% OFF',
                style: TextStyle(
                  fontSize: compact ? 10 : 11.5,
                  color: AppColors.discountRed,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class RatingLine extends StatelessWidget {
  final Product product;
  final bool compact;
  const RatingLine({super.key, required this.product, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          Icons.star_rounded,
          size: compact ? 14 : 17,
          color: AppColors.ratingYellow,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: product.rating.toStringAsFixed(1),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text: ' (${compactCount(product.reviewCount)})',
                  style: const TextStyle(color: AppColors.secondaryText),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 11 : 13,
              color: AppColors.primaryText,
            ),
          ),
        ),
      ],
    );
  }
}

class ListingAddToCartButton extends StatelessWidget {
  final Product product;
  final bool compact;
  const ListingAddToCartButton({
    super.key,
    required this.product,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final h = compact ? 34.0 : 40.0;
    return SizedBox(
      width: double.infinity,
      height: h,
      child: OutlinedButton(
        onPressed: product.inStock
            ? () => addToCartWithVariants(context, product)
            : null,
        style: OutlinedButton.styleFrom(
          minimumSize: Size(0, h),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          side: const BorderSide(color: AppColors.primaryText),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shopping_bag_outlined, size: compact ? 15 : 18),
              SizedBox(width: compact ? 5 : 8),
              Text(
                product.inStock ? 'Add to Cart' : 'Out of Stock',
                style: TextStyle(
                  fontSize: compact ? 12 : 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
