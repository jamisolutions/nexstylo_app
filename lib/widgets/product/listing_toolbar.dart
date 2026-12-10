import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';

/// "Results | Sort | Filter" row shared by Search Results and the category
/// screen. Active sort / filters are highlighted, with a count on Filter.
class ListingToolbar extends StatelessWidget {
  final Widget? leading;
  final bool sortActive;
  final int filterCount;
  final VoidCallback onSort;
  final VoidCallback onFilter;

  /// Extra trailing widget (e.g. the grid / list toggle).
  final Widget? trailing;

  /// Spread Sort / Filter across the row (category layout) instead of
  /// right-aligning them after [leading].
  final bool spread;

  const ListingToolbar({
    super.key,
    this.leading,
    required this.sortActive,
    required this.filterCount,
    required this.onSort,
    required this.onFilter,
    this.trailing,
    this.spread = false,
  });

  @override
  Widget build(BuildContext context) {
    final sort = _button(
      Icons.swap_vert_rounded,
      'Sort',
      onSort,
      active: sortActive,
      iconFirst: spread,
    );
    final filter = _button(
      Icons.tune_rounded,
      filterCount > 0 ? 'Filter ($filterCount)' : 'Filter',
      onFilter,
      active: filterCount > 0,
      iconFirst: true,
    );
    final divider = Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      color: AppColors.border,
    );
    return Padding(
      padding: AppSizes.screenH,
      child: Row(
        children: spread
            ? [
                Expanded(child: sort),
                divider,
                Expanded(child: filter),
                ?trailing,
              ]
            : [
                Expanded(child: leading ?? const SizedBox.shrink()),
                const SizedBox(width: 8),
                sort,
                divider,
                filter,
                ?trailing,
              ],
      ),
    );
  }

  Widget _button(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool active = false,
    bool iconFirst = true,
  }) {
    final color = active ? AppColors.discountRed : AppColors.primaryText;
    final iconW = Icon(icon, size: 21, color: color);
    final text = Text(
      label,
      maxLines: 1,
      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: color),
    );
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: iconFirst
                ? [iconW, const SizedBox(width: 8), Flexible(child: text)]
                : [Flexible(child: text), const SizedBox(width: 6), iconW],
          ),
        ),
      ),
    );
  }
}
