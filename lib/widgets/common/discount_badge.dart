import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Light pink "X% OFF" badge used on product cards and line items.
class DiscountBadge extends StatelessWidget {
  final int percent;
  final double fontSize;

  const DiscountBadge({super.key, required this.percent, this.fontSize = 11});

  @override
  Widget build(BuildContext context) {
    if (percent <= 0) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.lightPink,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$percent% OFF',
        style: TextStyle(
          color: AppColors.discountRed,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
