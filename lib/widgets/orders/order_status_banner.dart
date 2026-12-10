import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/order_model.dart';

/// Presentation for an order status (colours, icon, copy).
class OrderStatusStyle {
  final Color background;
  final Color accent;
  final IconData icon;
  final String title;
  final String message;
  final String trackMessage;

  const OrderStatusStyle({
    required this.background,
    required this.accent,
    required this.icon,
    required this.title,
    required this.message,
    required this.trackMessage,
  });

  factory OrderStatusStyle.of(OrderStatus status) {
    switch (status) {
      case OrderStatus.confirmed:
        return const OrderStatusStyle(
          background: AppColors.lightGreen,
          accent: AppColors.successGreen,
          icon: Icons.check_circle_outline_rounded,
          title: 'Order Confirmed',
          message: "We're getting your order ready",
          trackMessage: 'Your order is confirmed and will be packed soon.',
        );
      case OrderStatus.packed:
        return const OrderStatusStyle(
          background: AppColors.lightGreen,
          accent: AppColors.successGreen,
          icon: Icons.inventory_2_outlined,
          title: 'Packed',
          message: 'Your order is packed and ready to ship',
          trackMessage:
              'Your order is packed and will be handed to our '
              'delivery partner shortly.',
        );
      case OrderStatus.shipped:
        return const OrderStatusStyle(
          background: AppColors.lightGreen,
          accent: AppColors.successGreen,
          icon: Icons.local_shipping_outlined,
          title: 'Shipped',
          message: 'Your order is on its way',
          trackMessage:
              'Your order has been shipped and is on its way to '
              'your city.',
        );
      case OrderStatus.outForDelivery:
        return const OrderStatusStyle(
          background: AppColors.lightGreen,
          accent: AppColors.successGreen,
          icon: Icons.local_shipping_rounded,
          title: 'Out for Delivery',
          message: 'Your order is on the way!',
          trackMessage:
              'Your order is out for delivery and will reach you '
              'soon!',
        );
      case OrderStatus.delivered:
        return const OrderStatusStyle(
          background: AppColors.lightGreen,
          accent: AppColors.successGreen,
          icon: Icons.home_outlined,
          title: 'Delivered',
          message: 'Your order has been delivered',
          trackMessage: 'Your order has been delivered. We hope you love it!',
        );
      case OrderStatus.cancelled:
        return const OrderStatusStyle(
          background: AppColors.lightPink,
          accent: AppColors.discountRed,
          icon: Icons.cancel_outlined,
          title: 'Order Cancelled',
          message: 'This order was cancelled',
          trackMessage: 'This order was cancelled and will not be delivered.',
        );
    }
  }
}

/// Status banner at the top of Order Details: icon circle, status heading and
/// message on the left; expected / delivered / cancelled date on the right.
class OrderStatusBanner extends StatelessWidget {
  final Order order;
  final DateTime? expectedDelivery;

  const OrderStatusBanner({
    super.key,
    required this.order,
    required this.expectedDelivery,
  });

  @override
  Widget build(BuildContext context) {
    final style = OrderStatusStyle.of(order.status);
    final (String dateLabel, DateTime? date) = switch (order.status) {
      OrderStatus.delivered => ('Delivered on', order.deliveredAt),
      OrderStatus.cancelled => ('Cancelled on', order.cancelledAt),
      _ => ('Expected by', expectedDelivery),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: style.accent,
              shape: BoxShape.circle,
            ),
            child: Icon(style.icon, color: AppColors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  style.title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: style.accent,
                  ),
                ),
                const SizedBox(height: 3),
                Text(style.message, style: const TextStyle(fontSize: 12.5)),
              ],
            ),
          ),
          if (date != null) ...[
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  dateLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  DateFormatter.dayMon(date),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
