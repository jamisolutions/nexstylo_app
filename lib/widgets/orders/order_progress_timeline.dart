import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/order_model.dart';

class _Stage {
  final String label;
  final String sub;
  final IconData icon;
  const _Stage(this.label, this.sub, this.icon);
}

/// Horizontal order progress timeline: Order Confirmed → Shipped →
/// Out for Delivery → Delivered. Completed stages are green, pending grey.
class OrderProgressTimeline extends StatelessWidget {
  final Order order;
  const OrderProgressTimeline({super.key, required this.order});

  int get _completedIndex {
    switch (order.status) {
      case OrderStatus.confirmed:
      case OrderStatus.packed:
        return 0;
      case OrderStatus.shipped:
        return 1;
      case OrderStatus.outForDelivery:
        return 2;
      case OrderStatus.delivered:
        return 3;
      case OrderStatus.cancelled:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final deliveredSub = order.deliveredAt != null
        ? DateFormatter.dayMon(order.deliveredAt!)
        : '${DateFormatter.dayMon(DateFormatter.estimate(order.placedAt).start).split(',').last.trim()}–${DateFormatter.dayMon(DateFormatter.estimate(order.placedAt).end).split(',').last.trim()}';

    final stages = [
      _Stage(
        'Order Confirmed',
        DateFormatter.dayTime(order.placedAt),
        Icons.check_rounded,
      ),
      _Stage(
        'Shipped',
        _completedIndex >= 1 ? 'Done' : 'Soon',
        Icons.local_shipping_outlined,
      ),
      _Stage(
        'Out for Delivery',
        _completedIndex >= 2 ? 'Done' : 'Soon',
        Icons.inventory_2_outlined,
      ),
      _Stage('Delivered', deliveredSub, Icons.home_outlined),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(stages.length, (i) {
          return Expanded(
            child: _stageColumn(
              stages[i],
              i,
              i <= _completedIndex,
              isLast: i == stages.length - 1,
            ),
          );
        }),
      ),
    );
  }

  Widget _stageColumn(
    _Stage stage,
    int index,
    bool completed, {
    required bool isLast,
  }) {
    final color = completed ? AppColors.successGreen : AppColors.secondaryText;
    return Column(
      children: [
        Row(
          children: [
            // leading connector (hidden for first)
            Expanded(
              child: index == 0
                  ? const SizedBox()
                  : _connector(index <= _completedIndex),
            ),
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: completed ? AppColors.successGreen : AppColors.border,
                shape: BoxShape.circle,
              ),
              child: Icon(
                completed ? Icons.check_rounded : stage.icon,
                size: 16,
                color: completed ? AppColors.white : AppColors.secondaryText,
              ),
            ),
            // trailing connector (hidden for last)
            Expanded(
              child: isLast
                  ? const SizedBox()
                  : _connector(index + 1 <= _completedIndex),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          stage.label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: completed ? AppColors.primaryText : AppColors.secondaryText,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          stage.sub,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, color: color),
        ),
      ],
    );
  }

  Widget _connector(bool active) => Container(
    height: 2,
    color: active ? AppColors.successGreen : AppColors.border,
  );
}
