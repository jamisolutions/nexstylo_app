import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';

/// Light-green success header: green check circle with a few confetti
/// specks, a bold title and a supporting message.
class SuccessHeader extends StatelessWidget {
  final String title;
  final String message;

  const SuccessHeader({super.key, required this.title, required this.message});

  static const _confetti = <(double, double, Color, double)>[
    (-74, -18, AppColors.ratingYellow, 0.6),
    (-58, 14, AppColors.discountRed, -0.4),
    (-46, -34, Color(0xFF2EC4B6), 0.2),
    (-86, 6, Color(0xFF2EC4B6), 1.1),
    (56, -28, AppColors.ratingYellow, -0.7),
    (70, 8, AppColors.discountRed, 0.5),
    (48, 22, Color(0xFF2EC4B6), -1.0),
    (86, -12, AppColors.successGreen, 0.9),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
      decoration: BoxDecoration(
        color: AppColors.lightGreen.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 200,
            height: 72,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (final c in _confetti)
                  Transform.translate(
                    offset: Offset(c.$1, c.$2),
                    child: Transform.rotate(
                      angle: c.$4,
                      child: Container(
                        width: 7,
                        height: 3,
                        decoration: BoxDecoration(
                          color: c.$3,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.successGreen,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppColors.white,
                    size: 38,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.4,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}
