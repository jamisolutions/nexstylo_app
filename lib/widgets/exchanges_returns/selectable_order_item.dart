import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/order_model.dart';
import '../common/product_image.dart';
import '../common/quantity_selector.dart';

/// Order line with a checkbox for the exchange / return item picker.
/// Ineligible lines are greyed out and show why.
class SelectableOrderItem extends StatelessWidget {
  final OrderItem item;
  final bool selected;
  final bool enabled;
  final String? disabledReason;
  final int selectedQuantity;
  final int maxQuantity;
  final VoidCallback? onToggle;
  final ValueChanged<int>? onQuantityChanged;
  final VoidCallback? onOpen;

  const SelectableOrderItem({
    super.key,
    required this.item,
    required this.selected,
    required this.enabled,
    this.disabledReason,
    this.selectedQuantity = 1,
    this.maxQuantity = 1,
    this.onToggle,
    this.onQuantityChanged,
    this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: InkWell(
        onTap: enabled ? onToggle : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Checkbox(
                  value: selected,
                  onChanged: enabled ? (_) => onToggle?.call() : null,
                  activeColor: AppColors.primaryBlack,
                  side: const BorderSide(
                    color: AppColors.secondaryText,
                    width: 1.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 60,
                  height: 60,
                  color: AppColors.lightGrey,
                  child: ProductImage(assetPath: item.image),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.color}  |  ${item.size}  |  '
                      '${CurrencyFormatter.fromPaise(item.priceP)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                    if (!enabled && disabledReason != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        disabledReason!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.discountRed,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (selected && maxQuantity > 1) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Text(
                            'Qty ',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryText,
                            ),
                          ),
                          QuantitySelector(
                            quantity: selectedQuantity,
                            min: 1,
                            max: maxQuantity,
                            compact: true,
                            onIncrement: () =>
                                onQuantityChanged?.call(selectedQuantity + 1),
                            onDecrement: () =>
                                onQuantityChanged?.call(selectedQuantity - 1),
                          ),
                          Text(
                            '  of $maxQuantity',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                onPressed: onOpen,
                tooltip: 'View product',
                icon: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
