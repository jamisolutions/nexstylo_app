import 'package:flutter/material.dart';
import '../core/utils/currency_formatter.dart';
import '../models/checkout_model.dart';
import '../models/request_status_model.dart';

/// The single seller on NEXSTYLO (reference 23.png). Shown on Product
/// Details ("Sold by"), Seller Details and the policy pages, so every
/// screen describes the same store. Demo data.
class SellerInfo {
  final String name;
  final String label;
  final String tagline;
  final double rating;
  final String ratingCount;
  final String productsSold;
  final String experience;
  final String authenticity;
  final String about;

  const SellerInfo({
    required this.name,
    required this.label,
    required this.tagline,
    required this.rating,
    required this.ratingCount,
    required this.productsSold,
    required this.experience,
    required this.authenticity,
    required this.about,
  });
}

const SellerInfo kNexstyloSeller = SellerInfo(
  name: 'Nexstylo Retail',
  label: 'Official Brand Store',
  tagline: 'Fashion for Every You',
  rating: 4.6,
  ratingCount: '1.2L+',
  productsSold: '10L+',
  experience: '2+ Years',
  authenticity: '100%',
  about:
      "Nexstylo is your go-to fashion destination for stylish and affordable "
      "clothing. We bring you the latest trends in men's and women's fashion "
      'with a focus on quality, comfort and contemporary style.',
);

enum SellerPolicyId { returns, exchange, authenticity, shipping }

class SellerPolicy {
  final SellerPolicyId id;
  final String title;
  final String summary;
  final IconData icon;

  /// (heading, body) sections of the full policy.
  final List<(String, String)> sections;

  const SellerPolicy({
    required this.id,
    required this.title,
    required this.summary,
    required this.icon,
    required this.sections,
  });
}

final String _free = CurrencyFormatter.fromPaise(
  PricingService.freeDeliveryThresholdP,
);
final String _fee = CurrencyFormatter.fromPaise(PricingService.shippingChargeP);
const int _days = ReturnPolicy.windowDays;

/// Seller policies. Numbers come from the app's own rules (return window,
/// delivery threshold) so the policy text never disagrees with the flows.
final List<SellerPolicy> kSellerPolicies = [
  SellerPolicy(
    id: SellerPolicyId.returns,
    title: 'Return Policy',
    summary: '$_days-day easy return on eligible items',
    icon: Icons.assignment_return_outlined,
    sections: [
      (
        'Return window',
        'You can request a return within $_days days of delivery from My '
            'Orders → Order Details → Exchange / Return.',
      ),
      (
        'Eligible items',
        'Items must be unused, unwashed and returned with all original tags '
            'and packaging. Innerwear, socks and beauty products cannot be '
            'returned for hygiene reasons.',
      ),
      (
        'Pickup',
        "Once your return is approved, we'll arrange a free pickup at your "
            'doorstep, usually within 1–2 days.',
      ),
      (
        'Refunds',
        'Refunds are issued to the original payment method within 3–5 '
            'business days after the item passes a quality check. Cash on '
            'Delivery orders are refunded to your Nexstylo Wallet or bank '
            'account. Shipping charges are not refundable.',
      ),
    ],
  ),
  SellerPolicy(
    id: SellerPolicyId.exchange,
    title: 'Exchange Policy',
    summary: 'Easy exchange within $_days days',
    icon: Icons.swap_horiz_rounded,
    sections: [
      (
        'Exchange window',
        'Exchange for a different size within $_days days of delivery, '
            'subject to stock availability.',
      ),
      (
        'How it works',
        'We pick up the original item and deliver the replacement — no '
            'extra charge. You can track every step in My Exchanges & '
            'Returns.',
      ),
      (
        'Out of stock',
        'If the size you want is unavailable, you can request a return and '
            'refund instead.',
      ),
    ],
  ),
  SellerPolicy(
    id: SellerPolicyId.authenticity,
    title: 'Product Authenticity',
    summary: '100% genuine products',
    icon: Icons.verified_user_outlined,
    sections: [
      (
        'Official brand store',
        'Every product is sourced directly by Nexstylo Retail and sold '
            'through the official brand store.',
      ),
      (
        'Quality checked',
        'Items are inspected before dispatch and packed in tamper-proof '
            'packaging.',
      ),
      (
        'Our promise',
        'If you ever receive an item you believe is not genuine, contact '
            'support for a full refund.',
      ),
    ],
  ),
  SellerPolicy(
    id: SellerPolicyId.shipping,
    title: 'Shipping Policy',
    summary: 'Pan India delivery with multiple options',
    icon: Icons.local_shipping_outlined,
    sections: [
      (
        'Delivery charges',
        'Free standard delivery on orders of $_free and above. A flat $_fee '
            'delivery fee applies to smaller orders.',
      ),
      (
        'Delivery times',
        'Standard delivery takes 3–8 days depending on your location. '
            'Express delivery (2–3 days) is available in metro and major '
            'cities — check your pincode on any product page.',
      ),
      (
        'Cash on Delivery',
        'Cash on Delivery is available on eligible pincodes.',
      ),
      (
        'Order changes',
        'You can change the delivery address until the order is shipped and '
            'cancel it until it is out for delivery.',
      ),
    ],
  ),
];

SellerPolicy sellerPolicy(SellerPolicyId id) =>
    kSellerPolicies.firstWhere((p) => p.id == id);
