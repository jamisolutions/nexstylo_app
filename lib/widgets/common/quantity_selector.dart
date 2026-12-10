import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Minus / value / plus stepper. Respects [min] and [max] bounds.
class QuantitySelector extends StatelessWidget {
  final int quantity;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;
  final int min;
  final int max;
  final bool compact;

  const QuantitySelector({
    super.key,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
    this.min = 1,
    this.max = 10,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final canDec = quantity > min && onDecrement != null;
    final canInc = quantity < max && onIncrement != null;
    final pad = compact ? 6.0 : 8.0;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(Icons.remove_rounded, canDec ? onDecrement : null, pad),
          Container(
            constraints: BoxConstraints(minWidth: compact ? 28 : 36),
            alignment: Alignment.center,
            child: Text(
              '$quantity',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          _btn(Icons.add_rounded, canInc ? onIncrement : null, pad),
        ],
      ),
    );
  }

  Widget _btn(IconData icon, VoidCallback? onTap, double pad) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: EdgeInsets.all(pad),
        child: Icon(
          icon,
          size: compact ? 16 : 18,
          color: onTap == null ? AppColors.border : AppColors.primaryText,
        ),
      ),
    );
  }
}
