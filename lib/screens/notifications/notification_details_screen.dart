import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/routes/order_navigation.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/mock_notifications.dart';
import '../../data/mock_products.dart';
import '../../models/notification_model.dart';
import '../../models/product_model.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/notifications/notification_widgets.dart';
import '../../widgets/product/shoppable_product_card.dart';
import 'notification_navigation.dart';

/// Phase 3 · Screen 15 — Notification Details (13.png). Promotional
/// notifications show the campaign banner, coupon and featured products;
/// other notifications show only their own details and a relevant action.
class NotificationDetailsScreen extends StatefulWidget {
  final String notificationId;
  const NotificationDetailsScreen({super.key, required this.notificationId});

  @override
  State<NotificationDetailsScreen> createState() =>
      _NotificationDetailsScreenState();
}

class _NotificationDetailsScreenState extends State<NotificationDetailsScreen> {
  @override
  void initState() {
    super.initState();
    // Opening the details marks the notification read.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<NotificationProvider>().markRead(widget.notificationId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final n = provider.byId(widget.notificationId);

    if (n == null) {
      return NexstyloPageScaffold(
        header: HeaderIcons.searchBag,
        tab: null,
        body: EmptyStateWidget(
          icon: Icons.notifications_off_outlined,
          title: 'Notification not found',
          message: 'It may have been removed.',
          actionLabel: 'All Notifications',
          onAction: () => Navigator.pop(context),
        ),
      );
    }

    final campaign = campaignById(n.promoId);
    final v = NotificationVisual.of(n.kind);
    return NexstyloPageScaffold(
      header: HeaderIcons.searchBag,
      tab: null,
      children: [
        const ScreenHeading(
          title: 'Notification Details',
          subtitle: 'View complete details about this notification.',
        ),
        const SizedBox(height: 16),
        if (campaign != null) ...[
          PromotionalBanner(
            campaign: campaign,
            onShopNow: () => NotificationNavigation.shopCollection(
              context,
              category: campaign.category,
            ),
          ),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: v.tint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(v.icon, color: v.color, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    n.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    DateFormatter.dMonYTime(provider.timeOf(n)),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          n.fullText,
          style: const TextStyle(
            fontSize: 14.5,
            height: 1.5,
            color: AppColors.secondaryText,
          ),
        ),
        if (n.couponCode != null) ...[
          const SizedBox(height: 16),
          CouponCopyCard(code: n.couponCode!),
        ],
        if (campaign != null)
          _FeaturedProducts(campaign: campaign)
        else ...[
          const SizedBox(height: 22),
          _ActionFor(notification: n),
        ],
      ],
    );
  }
}

/// "Shop Featured Tops" + horizontally scrolling product cards.
class _FeaturedProducts extends StatelessWidget {
  final PromoCampaign campaign;
  const _FeaturedProducts({required this.campaign});

  @override
  Widget build(BuildContext context) {
    final products = kMockProducts
        .where((p) => p.categories.contains(campaign.category))
        .toList();
    if (products.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                campaign.featuredTitle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            InkWell(
              onTap: () => NotificationNavigation.shopCollection(
                context,
                category: campaign.category,
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Text(
                      'View All',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 18),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, c) {
            // Three cards fit on most phones; narrower screens scroll
            // instead of squeezing text and buttons.
            final width = ((c.maxWidth - 24) / 3).clamp(100.0, 200.0);
            final textScale = MediaQuery.textScalerOf(context).scale(1);
            final height = width / 0.92 + 8 + 72 * textScale + 60;
            return SizedBox(
              height: height,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: products.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) => SizedBox(
                  width: width,
                  child: ShoppableProductCard(product: products[i]),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// The one relevant action for non-promotional notifications.
class _ActionFor extends StatelessWidget {
  final AppNotification notification;
  const _ActionFor({required this.notification});

  @override
  Widget build(BuildContext context) {
    final n = notification;
    Product? product() => productById(n.productId ?? '');
    final (String label, VoidCallback onTap)? action = switch (n.kind) {
      NotificationKind.weekendSale => (
        'Shop the Sale',
        () => NotificationNavigation.shopCollection(
          context,
          discountedOnly: true,
        ),
      ),
      NotificationKind.rewards || NotificationKind.walletCredit => (
        'View Wallet',
        () => Navigator.pushNamed(context, AppRoutes.wallet),
      ),
      NotificationKind.accountUpdate || NotificationKind.membership => (
        'View Profile',
        () => Navigator.pushNamed(context, AppRoutes.profile),
      ),
      NotificationKind.outForDelivery when n.orderId != null => (
        'Track Order',
        () => OrderNavigation.trackOrder(context, n.orderId!),
      ),
      NotificationKind.delivered when n.orderId != null => (
        'View Order',
        () => OrderNavigation.orderDetails(context, n.orderId!),
      ),
      NotificationKind.priceDrop ||
      NotificationKind.backInStock when product() != null => (
        'View Product',
        () => Navigator.pushNamed(
          context,
          AppRoutes.productDetails,
          arguments: product(),
        ),
      ),
      _ => null,
    };
    if (action == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.md),
      child: PrimaryButton(label: action.$1, onPressed: action.$2),
    );
  }
}
