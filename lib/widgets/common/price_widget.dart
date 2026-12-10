import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';

/// Shows the current price (bold) with an optional strikethrough MRP.
class PriceWidget extends StatelessWidget {
  final int priceP;
  final int mrpP;
  final double priceSize;
  final double mrpSize;
  final bool showMrp;
  final MainAxisAlignment alignment;

  const PriceWidget({
    super.key,
    required this.priceP,
    required this.mrpP,
    this.priceSize = 16,
    this.mrpSize = 13,
    this.showMrp = true,
    this.alignment = MainAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    final hasMrp = showMrp && mrpP > priceP;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: alignment,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            CurrencyFormatter.fromPaise(priceP),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: priceSize,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryText,
            ),
          ),
        ),
        if (hasMrp) ...[
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              CurrencyFormatter.fromPaise(mrpP),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: mrpSize,
                color: AppColors.secondaryText,
                decoration: TextDecoration.lineThrough,
                decorationColor: AppColors.secondaryText,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
