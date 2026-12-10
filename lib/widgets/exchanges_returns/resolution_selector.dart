import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/request_status_model.dart';
import 'reason_selection_tile.dart';

/// Exchange / Return choice. [horizontal] renders two side-by-side cards
/// (Select Items step); otherwise two stacked rows (Details step).
/// The selected option gets a light blue background and blue border.
class ResolutionSelector extends StatelessWidget {
  final RequestType? value;
  final ValueChanged<RequestType> onChanged;
  final bool horizontal;

  const ResolutionSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.horizontal = true,
  });

  @override
  Widget build(BuildContext context) {
    final options = RequestType.values.map(_option).toList();
    if (horizontal) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: options[0]),
            const SizedBox(width: 12),
            Expanded(child: options[1]),
          ],
        ),
      );
    }
    return Column(
      children: [options[0], const SizedBox(height: 10), options[1]],
    );
  }

  Widget _option(RequestType type) {
    final selected = value == type;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? AppColors.lightBlue : AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selected ? AppColors.infoBlue : AppColors.border,
            width: selected ? 1.3 : 1,
          ),
        ),
        child: InkWell(
          onTap: () => onChanged(type),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: horizontal ? 16 : 12,
            ),
            child: Row(
              crossAxisAlignment: horizontal
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                RadioDot(selected: selected, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        type.label,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        type.description,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
