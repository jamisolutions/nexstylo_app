import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Horizontal 3-step checkout progress indicator.
/// completed = black circle + white check · current = black circle + number ·
/// upcoming = light grey circle.
class CheckoutStepper extends StatelessWidget {
  final int currentStep; // 0-based
  static const _labels = ['Address', 'Payment', 'Review'];

  const CheckoutStepper({super.key, required this.currentStep});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_labels.length * 2 - 1, (i) {
        if (i.isOdd) {
          final leftStep = i ~/ 2;
          final done = leftStep < currentStep;
          return Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.only(bottom: 22),
              color: done ? AppColors.primaryBlack : AppColors.border,
            ),
          );
        }
        final step = i ~/ 2;
        return _stepNode(step);
      }),
    );
  }

  Widget _stepNode(int step) {
    final completed = step < currentStep;
    final current = step == currentStep;

    final Color circleColor = completed || current
        ? AppColors.primaryBlack
        : AppColors.lightGrey;
    final Color contentColor = completed || current
        ? AppColors.white
        : AppColors.secondaryText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: circleColor, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: completed
              ? const Icon(
                  Icons.check_rounded,
                  size: 18,
                  color: AppColors.white,
                )
              : Text(
                  '${step + 1}',
                  style: TextStyle(
                    color: contentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        ),
        const SizedBox(height: 6),
        Text(
          _labels[step],
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: current ? FontWeight.w700 : FontWeight.w500,
            color: completed || current
                ? AppColors.primaryText
                : AppColors.secondaryText,
          ),
        ),
      ],
    );
  }
}
