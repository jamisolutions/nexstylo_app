/// Filter categories on the Notifications screen.
enum NotificationCategory { orders, offers, updates }

extension NotificationCategoryX on NotificationCategory {
  String get label => switch (this) {
    NotificationCategory.orders => 'Orders',
    NotificationCategory.offers => 'Offers',
    NotificationCategory.updates => 'Updates',
  };
}

/// Visual + navigation kind of a notification.
enum NotificationKind {
  outForDelivery,
  delivered,
  exchangeCompleted,
  refundProcessed,
  specialOffer,
  priceDrop,
  weekendSale,
  rewards,
  backInStock,
  accountUpdate,
  walletCredit,
  membership,
}

/// A local, mock in-app notification (no push service is involved).
class AppNotification {
  final String id;
  final NotificationCategory category;
  final NotificationKind kind;
  final String title;

  /// Short description shown in the list.
  final String message;

  /// Full description on Notification Details (falls back to [message]).
  final String? details;

  /// Offset from the notification seed time ("2 minutes ago", ...).
  final Duration age;

  final String? orderId;
  final String? requestId;
  final String? productId;
  final String? couponCode;

  /// Promotional collection id (e.g. the Trendy Tops campaign).
  final String? promoId;

  /// Absolute time for notifications raised in-app (e.g. a profile edit);
  /// seeded notifications use [age] relative to the feed's seed time.
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.category,
    required this.kind,
    required this.title,
    required this.message,
    required this.age,
    this.details,
    this.orderId,
    this.requestId,
    this.productId,
    this.couponCode,
    this.promoId,
    this.createdAt,
  });

  String get fullText => details ?? message;

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category.name,
    'kind': kind.name,
    'title': title,
    'message': message,
    'details': details,
    'createdAt': createdAt?.toIso8601String(),
    'orderId': orderId,
    'requestId': requestId,
    'productId': productId,
  };

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: j['id'] as String,
    category: NotificationCategory.values.byName(j['category'] as String),
    kind: NotificationKind.values.byName(j['kind'] as String),
    title: j['title'] as String,
    message: j['message'] as String,
    details: j['details'] as String?,
    age: Duration.zero,
    createdAt: j['createdAt'] == null
        ? null
        : DateTime.parse(j['createdAt'] as String),
    orderId: j['orderId'] as String?,
    requestId: j['requestId'] as String?,
    productId: j['productId'] as String?,
  );
}

/// A promotional campaign shown on Notification Details.
class PromoCampaign {
  final String id;
  final String label;
  final String headline;
  final String subheadline;
  final String blurb;
  final String image;
  final String category;
  final String couponCode;
  final String featuredTitle;

  const PromoCampaign({
    required this.id,
    required this.label,
    required this.headline,
    required this.subheadline,
    required this.blurb,
    required this.image,
    required this.category,
    required this.couponCode,
    required this.featuredTitle,
  });
}
