import '../core/constants/app_assets.dart';
import '../core/utils/currency_formatter.dart';
import '../models/notification_model.dart';
import 'mock_orders.dart';
import 'mock_products.dart';

/// The Trendy Tops campaign (reference 13.png). The list notification and the
/// details screen both use this one collection so the copy stays consistent.
const PromoCampaign kTrendyTopsCampaign = PromoCampaign(
  id: 'trendy_tops',
  label: 'SPECIAL OFFER',
  headline: '30% OFF',
  subheadline: 'on Trendy Tops',
  blurb: 'Refresh your wardrobe with the latest styles at unbeatable prices.',
  image: AppAssets.trendyTopsBanner,
  category: kTrendyTopsCategory,
  couponCode: 'TRENDY30',
  featuredTitle: 'Shop Featured Tops',
);

PromoCampaign? campaignById(String? id) =>
    id == kTrendyTopsCampaign.id ? kTrendyTopsCampaign : null;

String _priceDropMessage() {
  final p = productById('p_solid_shirt');
  if (p == null) return 'An item in your wishlist just got cheaper.';
  return 'The item in your wishlist is now '
      '${CurrencyFormatter.fromPaise(p.priceP)} (${p.discountPercent}% OFF).';
}

/// Mock notification feed (reference 12.png). Order, request and product ids
/// point at existing mock data so every notification opens a real screen.
List<AppNotification> buildMockNotifications() {
  final delivered = kMockOrders.first.id;
  return [
    const AppNotification(
      id: 'n_out_for_delivery',
      category: NotificationCategory.orders,
      kind: NotificationKind.outForDelivery,
      title: 'Order Out for Delivery',
      message:
          'Your order #NEX202409230125 is out for delivery and will reach '
          'you today.',
      age: Duration(minutes: 2),
      orderId: 'NEX202409230125',
    ),
    const AppNotification(
      id: 'n_trendy30',
      category: NotificationCategory.offers,
      kind: NotificationKind.specialOffer,
      title: 'Special Offer Just for You!',
      message: 'Get 30% OFF on trendy tops.\nUse code TRENDY30.',
      details:
          'Get 30% OFF on our exclusive range of trendy tops. Refresh your '
          'wardrobe with the latest styles at unbeatable prices.',
      age: Duration(hours: 1),
      couponCode: 'TRENDY30',
      promoId: 'trendy_tops',
    ),
    AppNotification(
      id: 'n_price_drop',
      category: NotificationCategory.offers,
      kind: NotificationKind.priceDrop,
      title: 'Price Drop Alert',
      message: _priceDropMessage(),
      age: const Duration(hours: 3),
      productId: 'p_solid_shirt',
    ),
    AppNotification(
      id: 'n_delivered',
      category: NotificationCategory.orders,
      kind: NotificationKind.delivered,
      title: 'Order Delivered',
      message: 'Your order #$delivered has been delivered. Hope you love it!',
      age: const Duration(days: 1),
      orderId: delivered,
    ),
    const AppNotification(
      id: 'n_weekend_sale',
      category: NotificationCategory.offers,
      kind: NotificationKind.weekendSale,
      title: 'Exclusive Weekend Sale',
      message: 'Flat 50% OFF on select styles.\nShop now before it ends!',
      details:
          'Up to 50% OFF on select styles this weekend. Discounts are already '
          'applied to the prices in the Shop — no code needed.',
      age: Duration(days: 2),
    ),
    const AppNotification(
      id: 'n_rewards',
      category: NotificationCategory.offers,
      kind: NotificationKind.rewards,
      title: 'Win Exciting Rewards!',
      message: 'Shop for ₹2,000 and get 100 Nexstylo Coins.',
      details:
          'Earn 1 Nexstylo Coin for every ₹100 you spend. Coins can be '
          'redeemed for demo wallet balance from Nexstylo Wallet. Coins and '
          'wallet balance in this prototype have no monetary value.',
      age: Duration(days: 3),
    ),
    const AppNotification(
      id: 'n_back_in_stock',
      category: NotificationCategory.updates,
      kind: NotificationKind.backInStock,
      title: 'Back in Stock',
      message: 'The sneakers you viewed are back in stock. Grab yours now!',
      age: Duration(days: 4),
      productId: 'p_classic_sneakers',
    ),
    const AppNotification(
      id: 'n_account_update',
      category: NotificationCategory.updates,
      kind: NotificationKind.accountUpdate,
      title: 'Account Update',
      message: 'Your profile information has been updated successfully.',
      details:
          'Your profile information was updated on this device. If you did '
          'not make this change, review your details in Profile > Edit.',
      age: Duration(days: 5),
    ),
    const AppNotification(
      id: 'n_exchange_done',
      category: NotificationCategory.orders,
      kind: NotificationKind.exchangeCompleted,
      title: 'Exchange Completed',
      message:
          'Your exchange #NEXR202409230125 is complete. Your new size is on '
          'its way.',
      age: Duration(days: 6),
      requestId: 'NEXR202409230125',
    ),
    const AppNotification(
      id: 'n_refund',
      category: NotificationCategory.orders,
      kind: NotificationKind.refundProcessed,
      title: 'Refund Processed',
      message:
          'The refund for return #NEXR202409150678 has been processed '
          '(simulated).',
      age: Duration(days: 7),
      requestId: 'NEXR202409150678',
    ),
    const AppNotification(
      id: 'n_wallet',
      category: NotificationCategory.updates,
      kind: NotificationKind.walletCredit,
      title: 'Wallet Credited',
      message: '₹200 was added to your Nexstylo Wallet (demo money).',
      details:
          '₹200 of demo balance was credited to your Nexstylo Wallet for a '
          'returned item. Wallet balance in this prototype has no monetary '
          'value.',
      age: Duration(days: 8),
    ),
    const AppNotification(
      id: 'n_membership',
      category: NotificationCategory.updates,
      kind: NotificationKind.membership,
      title: "You're a Gold Member",
      message: 'Enjoy Gold Tier perks with your 2,450 reward points.',
      details:
          'You reached Gold Tier in the Nexstylo membership programme. Keep '
          'shopping to earn more coins. Membership benefits are demo content.',
      age: Duration(days: 10),
    ),
  ];
}

/// Initially unread notifications (drives the "3" bell badge).
const Set<String> kInitiallyUnread = {
  'n_out_for_delivery',
  'n_trendy30',
  'n_price_drop',
};
