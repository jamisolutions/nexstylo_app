import '../models/support_article_model.dart';

/// Local demo help articles. Searched on the Help & Support screen.
const List<SupportArticle> kSupportArticles = [
  SupportArticle(
    id: 'a_track',
    topic: SupportTopic.trackOrder,
    title: 'How do I track my order?',
    body:
        'Open Profile > My Orders and tap Track Order on any order. The '
        'tracking timeline in this demo uses fictional courier data.',
  ),
  SupportArticle(
    id: 'a_delivery_time',
    topic: SupportTopic.trackOrder,
    title: 'When will my order be delivered?',
    body:
        'Most orders arrive in 3–5 days. The expected delivery date is shown '
        'on Order Details and Track Order.',
  ),
  SupportArticle(
    id: 'a_return_window',
    topic: SupportTopic.returnsRefunds,
    title: 'What is the return and exchange window?',
    body:
        'Delivered items can be exchanged or returned within 7 days of '
        'delivery from Order Details > Exchange / Return.',
  ),
  SupportArticle(
    id: 'a_refund_time',
    topic: SupportTopic.returnsRefunds,
    title: 'How long does a refund take?',
    body:
        'Refunds are shown after the returned item passes quality check. In '
        'this prototype refunds are simulated — no money is transferred.',
  ),
  SupportArticle(
    id: 'a_payment_failed',
    topic: SupportTopic.payments,
    title: 'My payment failed. What should I do?',
    body:
        'Retry with another method such as UPI, card or the Nexstylo Wallet. '
        'This demo never charges a real payment method.',
  ),
  SupportArticle(
    id: 'a_wallet',
    topic: SupportTopic.payments,
    title: 'How do I use my Nexstylo Wallet?',
    body:
        'Choose Wallets at checkout to pay from your demo wallet balance. '
        'Wallet money in this prototype has no monetary value.',
  ),
  SupportArticle(
    id: 'a_cod',
    topic: SupportTopic.payments,
    title: 'Is Cash on Delivery available?',
    body: 'Yes, COD can be selected on the payment step of checkout.',
  ),
  SupportArticle(
    id: 'a_profile',
    topic: SupportTopic.account,
    title: 'How do I update my profile?',
    body:
        'Go to Profile and tap Edit next to your name to change your name, '
        'mobile number or email address.',
  ),
  SupportArticle(
    id: 'a_password',
    topic: SupportTopic.account,
    title: 'I forgot my password',
    body:
        'On the Login screen tap Forgot Password and follow the steps. The '
        'reset is simulated in this demo.',
  ),
  SupportArticle(
    id: 'a_coupon_apply',
    topic: SupportTopic.coupons,
    title: 'How do I apply a coupon?',
    body:
        'Open Profile > My Coupons and tap Apply, or enter the code in your '
        'bag. Only one coupon can be used per order.',
  ),
  SupportArticle(
    id: 'a_coupon_invalid',
    topic: SupportTopic.coupons,
    title: 'Why is my coupon not working?',
    body:
        'Coupons can have a minimum order value, an expiry date, a '
        'collection restriction or be single-use. The message shown when '
        'applying explains which rule was not met.',
  ),
  SupportArticle(
    id: 'a_size',
    topic: SupportTopic.productInfo,
    title: 'How do I choose the right size?',
    body:
        'Each product page has a Size & Fit section. Between sizes? We '
        'recommend sizing up.',
  ),
  SupportArticle(
    id: 'a_care',
    topic: SupportTopic.productInfo,
    title: 'How should I care for my clothes?',
    body:
        'Machine wash cold with like colours, do not bleach and tumble dry '
        'low. See Material & Care on each product.',
  ),
  SupportArticle(
    id: 'a_app_slow',
    topic: SupportTopic.appSupport,
    title: 'The app is slow or not loading',
    body:
        'Close and reopen the app and check your connection. Your bag, '
        'wishlist and orders are saved on this device.',
  ),
  SupportArticle(
    id: 'a_notifications',
    topic: SupportTopic.appSupport,
    title: 'I am not getting notifications',
    body:
        'Notifications in this prototype are in-app only. Open Profile > '
        'Notifications to see them.',
  ),
  SupportArticle(
    id: 'a_faq_cancel',
    topic: SupportTopic.faqs,
    title: 'Can I change my delivery address after ordering?',
    body:
        'Yes, until the order is shipped. Open Order Details and tap Edit on '
        'the delivery address.',
  ),
  SupportArticle(
    id: 'a_faq_members',
    topic: SupportTopic.faqs,
    title: 'What are Nexstylo Coins?',
    body:
        'You earn 1 coin for every ₹100 spent. Redeem 100 coins for ₹10 of '
        'demo wallet balance from Nexstylo Wallet > Redeem Coins.',
  ),
  SupportArticle(
    id: 'a_faq_shipping',
    topic: SupportTopic.faqs,
    title: 'Is shipping free?',
    body:
        'Delivery is free on orders above ₹999. Below that a ₹70 charge '
        'applies unless a free-shipping coupon is used.',
  ),
];

List<SupportArticle> articlesFor(SupportTopic topic) =>
    kSupportArticles.where((a) => a.topic == topic).toList();
