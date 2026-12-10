import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/mock_tracking_data.dart';
import '../../models/order_model.dart';
import '../../models/request_status_model.dart';
import '../../models/tracking_model.dart';
import '../../providers/order_provider.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/information_banner.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/common/status_timelines.dart';
import '../../widgets/orders/address_summary.dart';
import '../../widgets/orders/order_status_banner.dart';

/// Phase 2 · Screen 2 — Track Order (reference 8.png, panel 2).
/// Reads the order's real status; opening this screen never advances it.
class TrackOrderScreen extends StatefulWidget {
  final String orderId;
  const TrackOrderScreen({super.key, required this.orderId});

  @override
  State<TrackOrderScreen> createState() => _TrackOrderScreenState();
}

class _TrackOrderScreenState extends State<TrackOrderScreen> {
  String get orderId => widget.orderId;
  Future<OrderTracking>? _remote;

  @override
  void initState() {
    super.initState();
    final provider = context.read<OrderProvider>();
    final order = provider.byId(orderId);
    if (provider.remote && order != null) {
      _remote = provider.trackOrder(order);
    }
  }

  static const _stageIcons = {
    TrackingStage.confirmed: Icons.check_rounded,
    TrackingStage.packed: Icons.inventory_2_outlined,
    TrackingStage.shipped: Icons.local_shipping_outlined,
    TrackingStage.outForDelivery: Icons.local_shipping_rounded,
    TrackingStage.delivered: Icons.home_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().byId(orderId);
    if (order == null) {
      return const NexstyloPageScaffold(
        header: HeaderIcons.supportBag,
        children: [
          SizedBox(height: 80),
          EmptyStateWidget(
            icon: Icons.local_shipping_outlined,
            title: 'Order not found',
            message: 'We could not find tracking for this order.',
          ),
        ],
      );
    }
    final style = OrderStatusStyle.of(order.status);

    if (_remote != null) {
      return FutureBuilder<OrderTracking>(
        future: _remote,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const NexstyloPageScaffold(
              header: HeaderIcons.supportBag,
              children: [
                SizedBox(height: 120),
                Center(child: CircularProgressIndicator()),
              ],
            );
          }
          return _page(context, order, snap.data!, style);
        },
      );
    }
    return _page(context, order, mockTrackingFor(order), style);
  }

  Widget _page(
    BuildContext context,
    Order order,
    OrderTracking tracking,
    OrderStatusStyle style,
  ) {
    return NexstyloPageScaffold(
      header: HeaderIcons.supportBag,
      bottom: PrimaryButton(
        label: 'Need Help?  Contact Support',
        leadingIcon: Icons.headset_mic_outlined,
        onPressed: () => AppDialogs.support(context, reference: order.id),
      ),
      children: [
        const ScreenHeading(
          title: 'Track Order',
          subtitle: "Follow your order's journey",
        ),
        const SizedBox(height: 16),
        _statusBanner(style),
        const SizedBox(height: 14),
        _summary(tracking, order),
        const SizedBox(height: 18),
        VerticalStatusTimeline(entries: _entries(tracking, order)),
        if (tracking.scans.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text(
            'Courier updates',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (final scan in tracking.scans.take(12))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    scan.title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    [
                      if (scan.location.isNotEmpty) scan.location,
                      if (scan.at != null) DateFormatter.dayMonTime(scan.at!),
                    ].join(' • '),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 18),
        _infoBanner(order),
        const SizedBox(height: 16),
        const Divider(height: 1),
        const SizedBox(height: 16),
        AddressSummary(title: 'Delivery Address', address: order.address),
      ],
    );
  }

  Widget _statusBanner(OrderStatusStyle style) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      ),
      child: Row(
        children: [
          Icon(
            style.icon == Icons.local_shipping_rounded ||
                    style.icon == Icons.local_shipping_outlined
                ? Icons.local_shipping_rounded
                : style.icon,
            size: 58,
            color: style.accent,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  style.title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: style.accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  style.trackMessage,
                  style: const TextStyle(fontSize: 13, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summary(OrderTracking t, Order order) {
    Widget cell(String label, String value) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.secondaryText,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
    Widget sep() => Container(width: 1, color: AppColors.border);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          cell(
            order.status == OrderStatus.delivered
                ? 'Delivered On'
                : 'Expected Delivery',
            order.status == OrderStatus.cancelled || t.expectedDelivery == null
                ? '—'
                : DateFormatter.dayMonYear(t.expectedDelivery!),
          ),
          sep(),
          cell('Tracking ID', t.trackingId),
          sep(),
          cell('Courier Partner', t.courierPartner),
        ],
      ),
    );
  }

  List<TimelineEntry> _entries(OrderTracking t, Order order) {
    final delivered = order.status == OrderStatus.delivered;
    final current = t.currentStage;
    return [
      for (final stage in TrackingStage.values)
        TimelineEntry(
          title: stage.label,
          icon: _stageIcons[stage],
          state: !t.isCompleted(stage)
              ? TimelineState.pending
              : (stage == current &&
                    !delivered &&
                    order.status != OrderStatus.cancelled)
              ? TimelineState.current
              : TimelineState.done,
          subtitle: t.stageTimes[stage] == null
              ? (order.status == OrderStatus.cancelled
                    ? 'Not applicable'
                    : 'Pending')
              : DateFormatter.dayMonTime(t.stageTimes[stage]!),
        ),
    ];
  }

  Widget _infoBanner(Order order) {
    switch (order.status) {
      case OrderStatus.cancelled:
        return InformationBanner(
          icon: Icons.info_outline_rounded,
          tone: BannerTone.pink,
          emphasizeTitle: false,
          title:
              'This order was cancelled'
              '${order.cancelledAt == null ? '' : ' on ${DateFormatter.fullDate(order.cancelledAt!)}'}'
              '. ${order.refundStatus ?? ''}',
        );
      case OrderStatus.delivered:
        return const InformationBanner(
          icon: Icons.info_outline_rounded,
          tone: BannerTone.blue,
          emphasizeTitle: false,
          title:
              'Not happy with your purchase? You can exchange or return '
              'eligible items within ${ReturnPolicy.windowDays} days of '
              'delivery.',
        );
      default:
        return const InformationBanner(
          icon: Icons.info_outline_rounded,
          tone: BannerTone.blue,
          emphasizeTitle: false,
          title:
              'Our delivery partner will contact you before reaching. '
              'Please keep your phone reachable.',
        );
    }
  }
}
