import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../models/product_model.dart';
import '../common/discount_badge.dart';
import '../common/price_widget.dart';
import '../common/product_image.dart';
import '../common/wishlist_button.dart';

/// Grid aspect ratio for [ProductCard]: the text block has a fixed height,
/// so narrow phones (< 360 px) need slightly taller cells.
double productCardAspectRatio(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 360 ? 0.53 : 0.56;

/// Grid / carousel product card: image, wishlist heart, name, price, discount.
class ProductCard extends StatelessWidget {
  final Product product;
  final double? width;
  final VoidCallback? onTap;

  const ProductCard({super.key, required this.product, this.width, this.onTap});

  @override
  Widget build(BuildContext context) {
    final card = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
          aspectRatio: 0.82,
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    color: AppColors.lightGrey,
                    child: ProductImage(assetPath: product.images.first),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: WishlistButton(product: product),
              ),
              if (product.bestseller)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lightGreen,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'BESTSELLER',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppColors.successGreen,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          product.name.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 4),
        PriceWidget(priceP: product.priceP, mrpP: product.mrpP, priceSize: 15),
        if (product.hasDiscount) ...[
          const SizedBox(height: 6),
          DiscountBadge(percent: product.discountPercent),
        ],
      ],
    );

    return GestureDetector(
      onTap:
          onTap ??
          () => Navigator.pushNamed(
            context,
            AppRoutes.productDetails,
            arguments: product,
          ),
      behavior: HitTestBehavior.opaque,
      child: width != null ? SizedBox(width: width, child: card) : card,
    );
  }
}
