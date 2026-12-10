import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../models/product_model.dart';
import '../../providers/wishlist_provider.dart';
import '../common/discount_badge.dart';
import '../common/price_widget.dart';
import '../common/product_image.dart';
import 'add_to_cart_sheet.dart';

/// Product card with a wishlist heart, price, discount badge and an outlined
/// "Add to Cart" button — used by My Wishlist and the featured products on
/// Notification Details. Tapping the card opens Product Details.
class ShoppableProductCard extends StatelessWidget {
  final Product product;

  /// Replaces the default heart behaviour (toggle) — e.g. remove with undo.
  final VoidCallback? onHeart;
  final double imageAspectRatio;

  const ShoppableProductCard({
    super.key,
    required this.product,
    this.onHeart,
    this.imageAspectRatio = 0.92,
  });

  @override
  Widget build(BuildContext context) {
    final liked = context.select<WishlistProvider, bool>(
      (w) => w.contains(product.id),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.productDetails,
        arguments: product,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: imageAspectRatio,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      color: AppColors.lightGrey,
                      child: ProductImage(assetPath: product.images.first),
                    ),
                  ),
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: Semantics(
                    button: true,
                    label: liked
                        ? 'Remove ${product.name} from wishlist'
                        : 'Add ${product.name} to wishlist',
                    child: InkResponse(
                      radius: 20,
                      onTap:
                          onHeart ??
                          () =>
                              context.read<WishlistProvider>().toggle(product),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          liked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 22,
                          color: liked
                              ? AppColors.discountRed
                              : AppColors.primaryText,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          PriceWidget(
            priceP: product.priceP,
            mrpP: product.mrpP,
            priceSize: 15.5,
            mrpSize: 12,
          ),
          if (product.hasDiscount) ...[
            const SizedBox(height: 6),
            DiscountBadge(percent: product.discountPercent),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: OutlinedButton(
              onPressed: () => addToCartWithVariants(context, product),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                side: const BorderSide(color: AppColors.primaryText),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const FittedBox(child: Text('Add to Cart')),
            ),
          ),
        ],
      ),
    );
  }
}
