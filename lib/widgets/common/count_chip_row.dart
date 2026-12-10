import 'package:flutter/material.dart';
import '../../core/constants/app_sizes.dart';
import 'category_chip.dart';

/// One filter option with a live count, e.g. "All (12)".
class CountChip<T> {
  final T value;
  final String label;
  final int count;
  const CountChip(this.value, this.label, this.count);
}

/// Horizontally scrollable filter chips (black selected, grey otherwise)
/// reusing [CategoryChip]. Used by Wishlist, My Coupons and Notifications.
class CountChipRow<T> extends StatelessWidget {
  final List<CountChip<T>> chips;
  final T selected;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;

  const CountChipRow({
    super.key,
    required this.chips,
    required this.selected,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSizes.screenPadding,
    ),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final c = chips[i];
          return Semantics(
            selected: c.value == selected,
            button: true,
            child: CategoryChip(
              label: '${c.label} (${c.count})',
              selected: c.value == selected,
              onTap: () => onSelected(c.value),
            ),
          );
        },
      ),
    );
  }
}
