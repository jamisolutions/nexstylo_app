import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/product_variant_model.dart';

/// Row of circular colour swatches. The selected swatch gets an outer ring.
class ColorSelector extends StatelessWidget {
  final List<ColorOption> colors;
  final String selected;
  final ValueChanged<String> onSelected;

  const ColorSelector({
    super.key,
    required this.colors,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 12,
      children: colors.map((c) {
        final isSelected = c.name == selected;
        return GestureDetector(
          onTap: () => onSelected(c.name),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? AppColors.primaryBlack : AppColors.border,
                width: isSelected ? 2 : 1,
              ),
            ),
            padding: const EdgeInsets.all(3),
            child: Container(
              decoration: BoxDecoration(
                color: c.color,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.border),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
