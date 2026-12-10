import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/checkout_model.dart';

/// Reusable price breakdown block (cart + review). Everything comes from a
/// single [PriceBreakdown] produced by [PricingService].
class PriceDetailsCard extends StatelessWidget {
  final PriceBreakdown price;
  final String? couponCode;
  final bool showSavingsBanner;

  const PriceDetailsCard({
    super.key,
    required this.price,
    this.couponCode,
    this.showSavingsBanner = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Icon(Icons.receipt_long_outlined, size: 20),
            SizedBox(width: 8),
            Text(
              'Price Details',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _row(
          'Total MRP (${price.itemCount} item${price.itemCount == 1 ? '' : 's'})',
          CurrencyFormatter.fromPaise(price.totalMrpP),
        ),
        const SizedBox(height: 10),
        _row(
          'Product Discount',
          '- ${CurrencyFormatter.fromPaise(price.productDiscountP)}',
          valueColor: AppColors.successGreen,
        ),
        if (price.couponDiscountP > 0) ...[
          const SizedBox(height: 10),
          _row(
            couponCode != null
                ? 'Coupon Discount ($couponCode)'
                : 'Coupon Discount',
            '- ${CurrencyFormatter.fromPaise(price.couponDiscountP)}',
            valueColor: AppColors.successGreen,
          ),
        ],
        const SizedBox(height: 10),
        _shippingRow(),
        const SizedBox(height: 14),
        const Divider(height: 1),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Total Payable',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            Text(
              CurrencyFormatter.fromPaise(price.totalPayableP),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        if (showSavingsBanner && price.totalSavingsP > 0) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_rounded,
                  size: 18,
                  color: AppColors.successGreen,
                ),
                const SizedBox(width: 8),
                Text(
                  'You are saving '
                  '${CurrencyFormatter.fromPaise(price.totalSavingsP)} on this order!',
                  style: const TextStyle(
                    color: AppColors.successGreen,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _row(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: AppColors.primaryText),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: valueColor ?? AppColors.primaryText,
          ),
        ),
      ],
    );
  }

  Widget _shippingRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: const [
            Text(
              'Shipping Charges',
              style: TextStyle(fontSize: 14, color: AppColors.primaryText),
            ),
            SizedBox(width: 4),
            Icon(
              Icons.info_outline_rounded,
              size: 15,
              color: AppColors.secondaryText,
            ),
          ],
        ),
        price.freeShipping
            ? Row(
                children: [
                  Text(
                    CurrencyFormatter.fromPaise(PricingService.shippingChargeP),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.secondaryText,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'FREE',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.successGreen,
                    ),
                  ),
                ],
              )
            : Text(
                CurrencyFormatter.fromPaise(price.shippingP),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ],
    );
  }
}
