import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/order_model.dart';
import '../common/discount_badge.dart';
import '../common/price_widget.dart';
import '../common/product_image.dart';

/// A compact order line item (thumbnail, name, variant, price). Used on the
/// order success screen and order detail dialogs.
class OrderItemCard extends StatelessWidget {
  final OrderItem item;
  final bool showChevron;

  /// Show quantity inline with the variant ("Beige | M | Qty: 1") instead of
  /// beside the name (Order Details layout).
  final bool inlineQuantity;
  final double thumbWidth;
  final double thumbHeight;
  final VoidCallback? onTap;

  const OrderItemCard({
    super.key,
    required this.item,
    this.showChevron = false,
    this.inlineQuantity = false,
    this.thumbWidth = 64,
    this.thumbHeight = 80,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: thumbWidth,
            height: thumbHeight,
            child: Container(
              color: AppColors.lightGrey,
              child: ProductImage(assetPath: item.image),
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
                  Expanded(
                    child: Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (!inlineQuantity)
                    Text(
                      'Qty: ${item.quantity}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                inlineQuantity
                    ? '${item.color}  |  ${item.size}  |  Qty: ${item.quantity}'
                    : '${item.color}  |  ${item.size}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.secondaryText,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PriceWidget(
                    priceP: item.priceP,
                    mrpP: item.mrpP,
                    priceSize: 14,
                  ),
                  DiscountBadge(percent: item.discountPercent),
                ],
              ),
            ],
          ),
        ),
        if (showChevron)
          const Padding(
            padding: EdgeInsets.only(left: 6, top: 28),
            child: Icon(
              Icons.chevron_right_rounded,
              color: AppColors.secondaryText,
            ),
          ),
      ],
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: row,
    );
  }
}
