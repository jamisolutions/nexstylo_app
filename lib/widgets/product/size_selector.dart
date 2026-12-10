import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Row of selectable size buttons. Selected = black fill + white text.
/// Unavailable sizes are disabled and struck through.
class SizeSelector extends StatelessWidget {
  final List<String> sizes;
  final String selected;
  final Set<String> disabled;
  final ValueChanged<String> onSelected;

  const SizeSelector({
    super.key,
    required this.sizes,
    required this.selected,
    required this.onSelected,
    this.disabled = const {},
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: sizes.map((size) {
        final isSelected = size == selected;
        final isDisabled = disabled.contains(size);

        return GestureDetector(
          onTap: isDisabled ? null : () => onSelected(size),
          child: Container(
            constraints: const BoxConstraints(minWidth: 54),
            height: 46,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primaryBlack : AppColors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDisabled
                    ? AppColors.border
                    : (isSelected ? AppColors.primaryBlack : AppColors.border),
              ),
            ),
            child: Text(
              size,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: isDisabled
                    ? AppColors.border
                    : (isSelected ? AppColors.white : AppColors.primaryText),
                decoration: isDisabled
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
                decorationColor: AppColors.secondaryText,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
