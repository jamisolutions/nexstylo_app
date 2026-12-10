enum CouponType { percent, flat, freeShipping }

/// A configurable mock coupon. All money fields are integer paise.
class Coupon {
  final String code;
  final String title;
  final String description;
  final CouponType type;

  /// For [CouponType.percent] this is the percentage (e.g. 10).
  /// For [CouponType.flat] this is the flat discount in paise.
  /// Unused for [CouponType.freeShipping].
  final int value;

  final int minSubtotalP; // eligibility threshold (paise)
  final int? maxDiscountP; // cap for percentage coupons
  final bool firstOrderOnly;

  // ---- Phase 3 (My Coupons) -------------------------------------------------

  /// Short headline on coupon cards, e.g. "10% OFF" / "Free Shipping".
  final String? headline;

  /// Eligibility line, e.g. "On orders above ₹2,499".
  final String? eligibility;

  /// Last valid day (inclusive). `null` = no expiry.
  final DateTime? validTill;

  /// When set, the discount only applies to products in this shop category
  /// (e.g. TRENDY30 → "Trendy Tops").
  final String? eligibleCategory;

  /// Single-use coupons cannot be applied again once an order used them.
  final bool singleUse;

  /// Backend coupon scoping: when non-null the discount only applies to
  /// products with these SKUs (`check-coupon` -> `eligibleProductIds`).
  final Set<String>? eligibleSkus;

  /// True for coupons returned by the backend (no first-order / shipping
  /// rules, validity dates unknown, the server re-checks at payment).
  final bool fromServer;

  const Coupon({
    required this.code,
    required this.title,
    required this.description,
    required this.type,
    required this.value,
    this.minSubtotalP = 0,
    this.maxDiscountP,
    this.firstOrderOnly = false,
    this.headline,
    this.eligibility,
    this.validTill,
    this.eligibleCategory,
    this.singleUse = true,
    this.eligibleSkus,
    this.fromServer = false,
  });

  /// Builds a coupon from the backend's `{couponType, discountType,
  /// couponCode, discount, minAmount, maxDiscount}` (rupees -> paise).
  factory Coupon.fromApi(Map<String, dynamic> j, {Iterable<String>? eligible}) {
    num n(dynamic v) => v is num ? v : (num.tryParse('$v') ?? 0);
    final percent = '${j['discountType']}'.toLowerCase() == 'percentage';
    final code = '${j['couponCode'] ?? ''}'.toUpperCase();
    final discount = n(j['discount']);
    final min = n(j['minAmount']);
    final cap = j['maxDiscount'] == null ? null : n(j['maxDiscount']);
    final label = percent
        ? '${discount % 1 == 0 ? discount.toInt() : discount}% OFF'
        : 'Flat ₹${discount % 1 == 0 ? discount.toInt() : discount} OFF';
    return Coupon(
      code: code,
      title: label,
      description: 'Use code: $code',
      type: percent ? CouponType.percent : CouponType.flat,
      value: percent ? discount.round() : (discount * 100).round(),
      minSubtotalP: (min * 100).round(),
      maxDiscountP: cap == null ? null : (cap * 100).round(),
      headline: label,
      eligibility: min > 0 ? 'On orders above ₹${min.round()}' : null,
      singleUse: false,
      eligibleSkus: eligible == null ? null : Set.of(eligible),
      fromServer: true,
    );
  }

  /// Whether the coupon is past its validity date at [now].
  bool isExpiredAt(DateTime now) {
    if (validTill == null) return false;
    final end = DateTime(
      validTill!.year,
      validTill!.month,
      validTill!.day,
    ).add(const Duration(days: 1));
    return !now.isBefore(end);
  }

  /// Computes the discount (paise) this coupon yields for [subtotalP].
  /// Returns 0 if the coupon is not applicable (free-shipping coupons never
  /// discount the subtotal; they waive the delivery charge instead).
  ///
  /// [cartSubtotalP] is the whole cart total when [subtotalP] is only the
  /// eligible part: the backend checks the minimum order against the whole
  /// cart but computes the discount on the eligible products only.
  int discountFor(
    int subtotalP, {
    bool isFirstOrder = true,
    int? cartSubtotalP,
  }) {
    if ((cartSubtotalP ?? subtotalP) < minSubtotalP) return 0;
    if (firstOrderOnly && !isFirstOrder) return 0;
    int discount;
    switch (type) {
      case CouponType.percent:
        discount = (subtotalP * value / 100).round();
        if (maxDiscountP != null && discount > maxDiscountP!) {
          discount = maxDiscountP!;
        }
        break;
      case CouponType.flat:
        discount = value;
        break;
      case CouponType.freeShipping:
        return 0;
    }
    return discount.clamp(0, subtotalP);
  }

  bool isEligible(
    int subtotalP, {
    bool isFirstOrder = true,
    int? cartSubtotalP,
  }) {
    if (type == CouponType.freeShipping) {
      return subtotalP > 0 &&
          subtotalP >= minSubtotalP &&
          (!firstOrderOnly || isFirstOrder);
    }
    return discountFor(
          subtotalP,
          isFirstOrder: isFirstOrder,
          cartSubtotalP: cartSubtotalP,
        ) >
        0;
  }
}
