import 'package:flutter/material.dart';
import 'cart_item_model.dart';
import 'coupon_model.dart';

/// A selectable mock payment method. No real payment data is ever collected.
class PaymentMethod {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool recommended;

  /// Human label stored on the order, e.g. "UPI (GPay)".
  final String orderLabel;

  const PaymentMethod({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.orderLabel,
    this.recommended = false,
  });

  bool get isCod => id == 'cod';
}

/// Immutable result of a price calculation. Everything is integer paise.
class PriceBreakdown {
  final int itemCount;
  final int totalMrpP;
  final int subtotalP; // selling price sum (before coupon)
  final int productDiscountP;
  final int couponDiscountP;
  final int shippingP;
  final int totalPayableP;

  const PriceBreakdown({
    required this.itemCount,
    required this.totalMrpP,
    required this.subtotalP,
    required this.productDiscountP,
    required this.couponDiscountP,
    required this.shippingP,
    required this.totalPayableP,
  });

  bool get freeShipping => shippingP == 0;

  /// Adds combos in the bag ([priceP] paid, [listP] normal total, [units]
  /// bundles). The backend never applies coupons to combos.
  PriceBreakdown withCombos({
    required int priceP,
    required int listP,
    required int units,
  }) => priceP == 0 && units == 0
      ? this
      : PriceBreakdown(
          itemCount: itemCount + units,
          totalMrpP: totalMrpP + listP,
          subtotalP: subtotalP + priceP,
          productDiscountP: productDiscountP + (listP - priceP),
          couponDiscountP: couponDiscountP,
          shippingP: shippingP,
          totalPayableP: totalPayableP + priceP,
        );

  /// Total savings vs. MRP (product discount + coupon discount).
  int get totalSavingsP => productDiscountP + couponDiscountP;

  Map<String, dynamic> toJson() => {
    'itemCount': itemCount,
    'totalMrpP': totalMrpP,
    'subtotalP': subtotalP,
    'productDiscountP': productDiscountP,
    'couponDiscountP': couponDiscountP,
    'shippingP': shippingP,
    'totalPayableP': totalPayableP,
  };

  factory PriceBreakdown.fromJson(Map<String, dynamic> j) => PriceBreakdown(
    itemCount: j['itemCount'] as int,
    totalMrpP: j['totalMrpP'] as int,
    subtotalP: j['subtotalP'] as int,
    productDiscountP: j['productDiscountP'] as int,
    couponDiscountP: j['couponDiscountP'] as int,
    shippingP: j['shippingP'] as int,
    totalPayableP: j['totalPayableP'] as int,
  );
}

/// The single, reusable pricing engine. Used by cart, checkout and orders so
/// every total in the app comes from exactly one place.
class PricingService {
  PricingService._();

  /// Free delivery above this selling subtotal (₹999).
  static const int freeDeliveryThresholdP = 99900;

  /// Flat shipping charge when below the threshold (₹70).
  static const int shippingChargeP = 7000;

  /// Next-tier offer threshold used for the "add ₹X more" banner (₹3,000).
  static const int extraOfferThresholdP = 300000;

  static PriceBreakdown calculate(
    List<CartItem> items, {
    Coupon? coupon,
    bool isFirstOrder = true,
    bool chargeShipping = true,
  }) {
    var totalMrp = 0;
    var subtotal = 0;
    var count = 0;
    for (final item in items) {
      totalMrp += item.lineMrpTotalP;
      subtotal += item.lineTotalP;
      count += item.quantity;
    }

    final productDiscount = totalMrp - subtotal;
    final couponBase = couponBaseP(items, coupon);
    final couponDiscount = coupon == null
        ? 0
        : coupon.discountFor(
            couponBase,
            isFirstOrder: isFirstOrder,
            cartSubtotalP: subtotal,
          );

    final waived =
        coupon != null &&
        coupon.type == CouponType.freeShipping &&
        coupon.isEligible(subtotal, isFirstOrder: isFirstOrder);
    final shipping =
        !chargeShipping || subtotal >= freeDeliveryThresholdP || subtotal == 0
        ? 0
        : waived
        ? 0
        : shippingChargeP;

    final payable = subtotal - couponDiscount + shipping;

    return PriceBreakdown(
      itemCount: count,
      totalMrpP: totalMrp,
      subtotalP: subtotal,
      productDiscountP: productDiscount,
      couponDiscountP: couponDiscount,
      shippingP: shipping,
      totalPayableP: payable < 0 ? 0 : payable,
    );
  }

  /// The subtotal a coupon's discount is computed on: every line, or only the
  /// lines in the coupon's [Coupon.eligibleCategory] collection.
  static int couponBaseP(List<CartItem> items, Coupon? coupon) {
    var base = 0;
    for (final item in items) {
      final category = coupon?.eligibleCategory;
      final skus = coupon?.eligibleSkus;
      if (skus != null) {
        if (skus.contains(item.product.id)) base += item.lineTotalP;
      } else if (category == null ||
          item.product.categories.contains(category)) {
        base += item.lineTotalP;
      }
    }
    return base;
  }

  /// Optional app-level usage rule (e.g. "already used") registered by the
  /// coupon wallet. Returns a message when the coupon must be blocked.
  static String? Function(Coupon coupon)? usageGate;

  /// Validates [coupon] for [items]: expiry, usage, collection and minimum
  /// order rules. Returns `null` when it can be applied, else a message.
  static String? couponError(
    Coupon coupon,
    List<CartItem> items, {
    bool isFirstOrder = true,
    DateTime? now,
  }) {
    if (coupon.isExpiredAt(now ?? DateTime.now())) {
      return 'This coupon has expired';
    }
    final usage = usageGate?.call(coupon);
    if (usage != null) return usage;
    if (coupon.firstOrderOnly && !isFirstOrder) {
      return 'This coupon is valid on your first order only';
    }
    final base = couponBaseP(items, coupon);
    final cartTotal = items.fold<int>(0, (s, i) => s + i.lineTotalP);
    if (coupon.eligibleSkus != null && base == 0) {
      return 'Coupon not applicable to selected products';
    }
    if (coupon.fromServer && cartTotal < coupon.minSubtotalP) {
      return 'Add items worth '
          '₹${(coupon.minSubtotalP / 100).round()} to use this coupon';
    }
    if (coupon.eligibleCategory != null && base == 0) {
      return 'Valid only on ${coupon.eligibleCategory} — add one to your bag';
    }
    if (!coupon.isEligible(
      base,
      isFirstOrder: isFirstOrder,
      cartSubtotalP: cartTotal,
    )) {
      if (coupon.minSubtotalP > 0) {
        return 'Add items worth '
            '₹${((coupon.minSubtotalP) / 100).round()} to use this coupon';
      }
      return 'This coupon is not applicable';
    }
    return null;
  }

  /// Amount still needed to unlock the next offer tier, or 0 if already met.
  static int amountToNextOfferP(int subtotalP) {
    final remaining = extraOfferThresholdP - subtotalP;
    return remaining > 0 ? remaining : 0;
  }
}
