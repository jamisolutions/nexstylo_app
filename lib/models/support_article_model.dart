/// Help & Support topics (reference 11.png, panel 6).
enum SupportTopic {
  trackOrder,
  returnsRefunds,
  payments,
  account,
  coupons,
  productInfo,
  appSupport,
  faqs,
}

/// A local help article. Content is demo copy, not a live knowledge base.
class SupportArticle {
  final String id;
  final SupportTopic topic;
  final String title;
  final String body;

  const SupportArticle({
    required this.id,
    required this.topic,
    required this.title,
    required this.body,
  });

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) || body.toLowerCase().contains(q);
  }
}
