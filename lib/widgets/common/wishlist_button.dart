import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/product_model.dart';
import '../../providers/wishlist_provider.dart';

/// Heart toggle wired to the shared wishlist. Reflects state on every card.
class WishlistButton extends StatelessWidget {
  final Product product;
  final double size;
  final bool filledBackground;

  const WishlistButton({
    super.key,
    required this.product,
    this.size = 20,
    this.filledBackground = true,
  });

  @override
  Widget build(BuildContext context) {
    final wishlist = context.watch<WishlistProvider>();
    final active = wishlist.contains(product.id);

    final icon = Icon(
      active ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      size: size,
      color: active ? AppColors.discountRed : AppColors.primaryText,
    );

    return GestureDetector(
      onTap: () => context.read<WishlistProvider>().toggle(product),
      behavior: HitTestBehavior.opaque,
      child: filledBackground
          ? Container(
              padding: const EdgeInsets.all(7),
              decoration: const BoxDecoration(
                color: AppColors.white,
                shape: BoxShape.circle,
              ),
              child: icon,
            )
          : Padding(padding: const EdgeInsets.all(4), child: icon),
    );
  }
}
