import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/coupon_model.dart';
import '../../providers/coupon_provider.dart';

/// Accent colours for available coupons (orange, green, pink, blue).
const List<(Color, Color)> _accents = [
  (AppColors.offerOrange, AppColors.lightOrange),
  (AppColors.successGreen, AppColors.lightGreen),
  (AppColors.discountRed, AppColors.lightPink),
  (AppColors.infoBlue, AppColors.lightBlue),
];

/// Grey pill for Used / Expired coupons.
class CouponStatusBadge extends StatelessWidget {
  final CouponState state;
  const CouponStatusBadge({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        state == CouponState.used ? 'Used' : 'Expired',
        style: const TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
      ),
    );
  }
}

/// Coupon card: coloured icon block, code, headline, eligibility, validity
/// and an Apply button (available) or a status badge (used / expired).
class CouponCard extends StatelessWidget {
  final Coupon coupon;
  final CouponState state;
  final int accentIndex;
  final DateTime? usedOn;
  final bool applied;
  final VoidCallback onApply;

  const CouponCard({
    super.key,
    required this.coupon,
    required this.state,
    required this.accentIndex,
    required this.onApply,
    this.usedOn,
    this.applied = false,
  });

  @override
  Widget build(BuildContext context) {
    final active = state == CouponState.available;
    final (accent, tint) = active
        ? _accents[accentIndex % _accents.length]
        : (AppColors.secondaryText, AppColors.border);
    final textColor = active ? AppColors.primaryText : AppColors.secondaryText;

    final String validity;
    if (state == CouponState.used && usedOn != null) {
      validity = 'Used on ${DateFormatter.dMonY(usedOn!)}';
    } else if (coupon.validTill == null) {
      validity = 'No expiry';
    } else if (state == CouponState.expired) {
      validity = 'Expired on ${DateFormatter.dMonY(coupon.validTill!)}';
    } else {
      validity = 'Valid till ${DateFormatter.dMonY(coupon.validTill!)}';
    }

    return Semantics(
      label:
          '${coupon.code}, ${coupon.headline ?? coupon.title}, '
          '${state.name}',
      child: Container(
        decoration: BoxDecoration(
          color: active ? AppColors.white : AppColors.lightGrey,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 58,
                color: tint,
                alignment: Alignment.center,
                child: Icon(Icons.local_offer_rounded, color: accent, size: 26),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        coupon.code,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        coupon.headline ?? coupon.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: active ? accent : AppColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        coupon.eligibility ?? coupon.description,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        validity,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Center(
                  child: active
                      ? (applied
                            ? const Text(
                                'Applied',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.successGreen,
                                ),
                              )
                            : SizedBox(
                                height: 34,
                                child: OutlinedButton(
                                  onPressed: onApply,
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(64, 34),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    backgroundColor: AppColors.lightGreen,
                                    foregroundColor: AppColors.successGreen,
                                    side: BorderSide.none,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  child: const Text('Apply'),
                                ),
                              ))
                      : CouponStatusBadge(state: state),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
