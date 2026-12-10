import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';

enum BannerTone { green, pink, grey, blue }

/// A soft rounded banner with a leading icon, title and optional subtitle.
/// Used for free-delivery, secure-payment, save-for-later, offers, etc.
class InformationBanner extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final BannerTone tone;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;

  /// When false the title renders as regular body text (info-only banners).
  final bool emphasizeTitle;

  const InformationBanner({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.tone = BannerTone.green,
    this.trailing,
    this.onTap,
    this.iconColor,
    this.emphasizeTitle = true,
  });

  Color get _bg {
    switch (tone) {
      case BannerTone.green:
        return AppColors.lightGreen;
      case BannerTone.pink:
        return AppColors.lightPink;
      case BannerTone.grey:
        return AppColors.lightGrey;
      case BannerTone.blue:
        return AppColors.lightBlue;
    }
  }

  Color get _accent {
    switch (tone) {
      case BannerTone.green:
        return AppColors.successGreen;
      case BannerTone.pink:
        return AppColors.discountRed;
      case BannerTone.grey:
        return AppColors.primaryText;
      case BannerTone.blue:
        return AppColors.infoBlue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor ?? _accent, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: emphasizeTitle
                        ? TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: tone == BannerTone.green
                                ? AppColors.successGreen
                                : AppColors.primaryText,
                          )
                        : const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: AppColors.primaryText,
                          ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
