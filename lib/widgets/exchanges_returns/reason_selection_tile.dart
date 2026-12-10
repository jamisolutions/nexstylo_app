import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// A selectable radio row for a return / exchange reason. The selected row
/// gets a black filled check indicator and a light grey background.
class RequestReasonTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const RequestReasonTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? AppColors.lightGrey : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: selected
                  ? null
                  : const Border(
                      bottom: BorderSide(color: AppColors.lightGrey),
                    ),
            ),
            child: Row(
              children: [
                RadioDot(selected: selected),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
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

/// Black filled circle with a white check when selected, grey ring otherwise.
class RadioDot extends StatelessWidget {
  final bool selected;
  final double size;
  const RadioDot({super.key, required this.selected, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? AppColors.primaryBlack : AppColors.white,
        border: selected
            ? null
            : Border.all(color: AppColors.secondaryText, width: 1.3),
      ),
      child: selected
          ? Icon(Icons.check_rounded, size: size * 0.64, color: AppColors.white)
          : null,
    );
  }
}
