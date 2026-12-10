import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/order_model.dart';

/// Coloured status pill for an order (green for active/delivered, red for
/// cancelled).
class OrderStatusBadge extends StatelessWidget {
  final OrderStatus status;
  const OrderStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    late final Color bg;
    late final Color fg;
    late final IconData icon;

    switch (status) {
      case OrderStatus.cancelled:
        bg = AppColors.lightPink;
        fg = AppColors.discountRed;
        icon = Icons.cancel_rounded;
        break;
      case OrderStatus.delivered:
        bg = AppColors.lightGreen;
        fg = AppColors.successGreen;
        icon = Icons.check_circle_rounded;
        break;
      case OrderStatus.outForDelivery:
        bg = AppColors.lightGreen;
        fg = AppColors.successGreen;
        icon = Icons.local_shipping_rounded;
        break;
      case OrderStatus.packed:
        bg = AppColors.lightGreen;
        fg = AppColors.successGreen;
        icon = Icons.inventory_2_outlined;
        break;
      case OrderStatus.shipped:
        bg = AppColors.lightGreen;
        fg = AppColors.successGreen;
        icon = Icons.local_shipping_outlined;
        break;
      case OrderStatus.confirmed:
        bg = AppColors.lightGreen;
        fg = AppColors.successGreen;
        icon = Icons.check_circle_outline_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
