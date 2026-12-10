import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../data/mock_notifications.dart';
import '../../data/mock_products.dart';
import '../../models/notification_model.dart';
import '../common/product_image.dart';

/// Icon, foreground and tint for each notification kind.
class NotificationVisual {
  final IconData icon;
  final Color color;
  final Color tint;
  const NotificationVisual(this.icon, this.color, this.tint);

  static NotificationVisual of(NotificationKind k) => switch (k) {
    NotificationKind.outForDelivery => const NotificationVisual(
      Icons.local_shipping_rounded,
      AppColors.infoBlue,
      AppColors.lightBlue,
    ),
    NotificationKind.delivered => const NotificationVisual(
      Icons.inventory_2_rounded,
      AppColors.successGreen,
      AppColors.lightGreen,
    ),
    NotificationKind.exchangeCompleted => const NotificationVisual(
      Icons.swap_horiz_rounded,
      AppColors.successGreen,
      AppColors.lightGreen,
    ),
    NotificationKind.refundProcessed => const NotificationVisual(
      Icons.currency_rupee_rounded,
      AppColors.successGreen,
      AppColors.lightGreen,
    ),
    NotificationKind.specialOffer => const NotificationVisual(
      Icons.discount_rounded,
      AppColors.discountRed,
      AppColors.lightPink,
    ),
    NotificationKind.priceDrop => const NotificationVisual(
      Icons.favorite_rounded,
      AppColors.discountRed,
      AppColors.lightPink,
    ),
    NotificationKind.weekendSale => const NotificationVisual(
      Icons.discount_rounded,
      AppColors.offerOrange,
      AppColors.lightOrange,
    ),
    NotificationKind.rewards => const NotificationVisual(
      Icons.card_giftcard_rounded,
      AppColors.discountRed,
      AppColors.lightPink,
    ),
    NotificationKind.backInStock => const NotificationVisual(
      Icons.inventory_rounded,
      AppColors.infoBlue,
      AppColors.lightBlue,
    ),
    NotificationKind.accountUpdate => const NotificationVisual(
      Icons.notifications_rounded,
      AppColors.infoBlue,
      AppColors.lightBlue,
    ),
    NotificationKind.walletCredit => const NotificationVisual(
      Icons.account_balance_wallet_rounded,
      AppColors.walletPurple,
      AppColors.lightPurple,
    ),
    NotificationKind.membership => const NotificationVisual(
      Icons.workspace_premium_rounded,
      AppColors.membershipGold,
      AppColors.lightGold,
    ),
  };
}

/// Square rounded icon — or a photo for offer / product notifications.
class NotificationIcon extends StatelessWidget {
  final AppNotification notification;
  final double size;
  const NotificationIcon({
    super.key,
    required this.notification,
    this.size = 56,
  });

  /// Photo for promo and back-in-stock notifications (from real data).
  String? get _image {
    final promo = campaignById(notification.promoId);
    if (promo != null) return promo.image;
    if (notification.kind == NotificationKind.backInStock) {
      return productById(notification.productId ?? '')?.images.first;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final v = NotificationVisual.of(notification.kind);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: size,
        height: size,
        color: image == null ? v.tint : AppColors.lightGrey,
        alignment: Alignment.center,
        child: image == null
            ? Icon(v.icon, color: v.color, size: size * 0.5)
            : ProductImage(
                assetPath: image,
                width: size,
                height: size,
                fit: BoxFit.cover,
              ),
      ),
    );
  }
}

/// Notification row. Unread rows get a very light blue background.
class NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final String timeLabel;
  final bool unread;
  final VoidCallback onTap;

  const NotificationTile({
    super.key,
    required this.notification,
    required this.timeLabel,
    required this.unread,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${unread ? 'Unread. ' : ''}${notification.title}',
      button: true,
      child: Material(
        color: unread ? AppColors.lightBlue : AppColors.white,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            child: Row(
              children: [
                NotificationIcon(notification: notification),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        notification.message,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: AppColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        timeLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.secondaryText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Large pink campaign banner: label, headline, copy, photo and Shop Now.
class PromotionalBanner extends StatelessWidget {
  final PromoCampaign campaign;
  final VoidCallback onShopNow;
  const PromotionalBanner({
    super.key,
    required this.campaign,
    required this.onShopNow,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        color: const Color(0xFFF9D9E3),
        child: AspectRatio(
          aspectRatio: 1.84,
          child: LayoutBuilder(
            builder: (context, c) {
              final scale = (c.maxWidth / 360).clamp(0.8, 1.3);
              return Stack(
                children: [
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    width: c.maxWidth * 0.52,
                    child: Image.asset(
                      campaign.image,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                  Positioned(
                    left: 16 * scale,
                    top: 0,
                    bottom: 0,
                    width: c.maxWidth * 0.48 - 16 * scale - 6,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          campaign.label,
                          style: TextStyle(
                            fontSize: 10.5 * scale,
                            letterSpacing: 2.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: 4 * scale),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            campaign.headline,
                            style: TextStyle(
                              fontSize: 34 * scale,
                              height: 1.05,
                              fontWeight: FontWeight.w800,
                              color: AppColors.discountRed,
                            ),
                          ),
                        ),
                        Text(
                          campaign.subheadline,
                          style: TextStyle(
                            fontSize: 16 * scale,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: 6 * scale),
                        Text(
                          campaign.blurb,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11 * scale,
                            height: 1.35,
                            color: AppColors.secondaryText,
                          ),
                        ),
                        SizedBox(height: 10 * scale),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            height: 34 * scale,
                            child: ElevatedButton(
                              onPressed: onShopNow,
                              style: ElevatedButton.styleFrom(
                                minimumSize: Size(0, 34 * scale),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16 * scale,
                                ),
                                shape: const StadiumBorder(),
                                textStyle: TextStyle(
                                  fontSize: 13 * scale,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('Shop Now'),
                                  SizedBox(width: 6 * scale),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16 * scale,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Light pink coupon box with a dashed border, the code and a Copy button.
/// Copying never marks the coupon as used.
class CouponCopyCard extends StatelessWidget {
  final String code;
  const CouponCopyCard({super.key, required this.code});

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Coupon code $code copied')));
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashedBorderPainter(),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
        decoration: BoxDecoration(
          color: AppColors.lightPink,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Use Code',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.discountRed,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      code,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.discountRed,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _copy(context),
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: const Text('Copy Code'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 42),
                backgroundColor: AppColors.white,
                foregroundColor: AppColors.primaryText,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.pinkBorder
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      );
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
