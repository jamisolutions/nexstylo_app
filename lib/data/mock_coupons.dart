import '../models/coupon_model.dart';

/// Configurable mock coupon rules.
///
/// - NEXNEW : 10% off eligible first orders.
/// - NEX200 : ₹200 off eligible orders above ₹2,499.
/// - NEX5   : 5% off eligible orders above ₹3,000.
final List<Coupon> kMockCoupons = [
  const Coupon(
    code: 'NEXNEW',
    title: 'Get 10% off on your first order',
    description: 'Use code: NEXNEW',
    type: CouponType.percent,
    value: 10,
    maxDiscountP: 50000, // cap ₹500
    firstOrderOnly: true,
  ),
  const Coupon(
    code: 'NEX200',
    title: 'Flat ₹200 off on orders above ₹2,499',
    description: 'Use code: NEX200',
    type: CouponType.flat,
    value: 20000, // ₹200
    minSubtotalP: 249900,
  ),
  const Coupon(
    code: 'NEX5',
    title: 'Get extra 5% off on orders above ₹3,000',
    description: 'Use code: NEX5',
    type: CouponType.percent,
    value: 5,
    minSubtotalP: 300000,
  ),
];

/// Demo clock for coupon validity: dates are relative to today so the
/// Available / Used / Expired examples always behave the same way.
DateTime _today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

/// The customer's coupon wallet ("My Coupons", reference 11.png). Codes
/// follow the reference; validity dates are relative to the demo clock.
final List<Coupon> kAccountCoupons = [
  Coupon(
    code: 'WELCOME10',
    title: 'Get 10% off on your first order',
    description: 'Use code: WELCOME10',
    headline: '10% OFF',
    eligibility: 'On your first order',
    type: CouponType.percent,
    value: 10,
    maxDiscountP: 50000,
    firstOrderOnly: true,
    validTill: _today().add(const Duration(days: 25)),
  ),
  Coupon(
    code: 'FASHION20',
    title: 'Get 20% off on orders above ₹2,499',
    description: 'Use code: FASHION20',
    headline: '20% OFF',
    eligibility: 'On orders above ₹2,499',
    type: CouponType.percent,
    value: 20,
    maxDiscountP: 100000,
    minSubtotalP: 249900,
    validTill: _today().add(const Duration(days: 40)),
  ),
  Coupon(
    code: 'FREESHIP',
    title: 'Free shipping on orders above ₹999',
    description: 'Use code: FREESHIP',
    headline: 'Free Shipping',
    eligibility: 'On orders above ₹999',
    type: CouponType.freeShipping,
    value: 0,
    minSubtotalP: 99900,
    validTill: _today().add(const Duration(days: 90)),
  ),
  Coupon(
    code: 'TRENDY30',
    title: 'Get 30% off on Trendy Tops',
    description: 'Use code: TRENDY30',
    headline: '30% OFF',
    eligibility: 'On the Trendy Tops collection',
    type: CouponType.percent,
    value: 30,
    eligibleCategory: 'Trendy Tops',
    validTill: _today().add(const Duration(days: 14)),
  ),
  Coupon(
    code: 'STYLE15',
    title: 'Get 15% off on all fashion products',
    description: 'Use code: STYLE15',
    headline: '15% OFF',
    eligibility: 'On all fashion products',
    type: CouponType.percent,
    value: 15,
    maxDiscountP: 75000,
    validTill: _today().add(const Duration(days: 20)),
  ),
  Coupon(
    code: 'EXTRA500',
    title: 'Flat ₹500 off on orders above ₹4,999',
    description: 'Use code: EXTRA500',
    headline: 'Flat ₹500 OFF',
    eligibility: 'On orders above ₹4,999',
    type: CouponType.flat,
    value: 50000,
    minSubtotalP: 499900,
    validTill: _today().subtract(const Duration(days: 4)),
  ),
];

/// Seeded usage history: STYLE15 was used on a past demo order.
Map<String, DateTime> seedUsedCoupons() => {
  'STYLE15': _today().subtract(const Duration(days: 12)),
};

Coupon? findCoupon(String code) {
  final normalized = code.trim().toUpperCase();
  for (final c in [...kMockCoupons, ...kAccountCoupons]) {
    if (c.code == normalized) return c;
  }
  return null;
}
