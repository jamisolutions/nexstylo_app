import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/cart_item_model.dart';
import '../common/discount_badge.dart';
import '../common/price_widget.dart';
import '../common/product_image.dart';
import '../common/quantity_selector.dart';
import '../common/wishlist_button.dart';

/// A single cart line item (reference screen 4).
class CartItemCard extends StatelessWidget {
  final CartItem item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onDelete;

  const CartItemCard({
    super.key,
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final swatch = _swatchColor();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 92,
                height: 116,
                child: Container(
                  color: AppColors.lightGrey,
                  child: ProductImage(assetPath: item.product.images.first),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.product.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.product.subtitle,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      WishlistButton(
                        product: item.product,
                        size: 20,
                        filledBackground: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      // The backend cart has no colour (each colourway is its own
                      // product), so the row is hidden when none is known.
                      if (item.color.isNotEmpty) ...[
                        Text('Color: ', style: _metaStyle),
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: swatch,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.border),
                          ),
                        ),
                        Text(
                          item.color,
                          style: _metaStyle.copyWith(
                            color: AppColors.primaryText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 9),
                      ],
                      Text('Size: ', style: _metaStyle),
                      Text(
                        item.size,
                        style: _metaStyle.copyWith(
                          color: AppColors.primaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PriceWidget(
                        priceP: item.unitPriceP,
                        mrpP: item.unitMrpP,
                        priceSize: 15,
                      ),
                      DiscountBadge(percent: item.product.discountPercent),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      QuantitySelector(
                        quantity: item.quantity,
                        onIncrement: onIncrement,
                        onDecrement: onDecrement,
                        compact: true,
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: onDelete,
                        behavior: HitTestBehavior.opaque,
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          size: 22,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(
              Icons.local_shipping_outlined,
              size: 16,
              color: AppColors.secondaryText,
            ),
            const SizedBox(width: 6),
            Text(
              'Delivery by ${DateFormatter.estimate().by}',
              style: _metaStyle,
            ),
          ],
        ),
      ],
    );
  }

  TextStyle get _metaStyle =>
      const TextStyle(fontSize: 12.5, color: AppColors.secondaryText);

  Color _swatchColor() {
    for (final c in item.product.colors) {
      if (c.name == item.color) return c.color;
    }
    return AppColors.border;
  }
}
