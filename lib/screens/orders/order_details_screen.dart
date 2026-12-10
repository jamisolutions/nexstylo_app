import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/routes/order_navigation.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/mock_products.dart';
import '../../data/mock_tracking_data.dart';
import '../../models/order_model.dart';
import '../../models/request_status_model.dart';
import '../../providers/exchange_return_provider.dart';
import '../../providers/order_provider.dart';
import '../returns/return_request_screen.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/information_banner.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/exchanges_returns/request_status_badge.dart';
import '../../widgets/orders/address_summary.dart';
import '../../widgets/orders/order_item_card.dart';
import '../../widgets/orders/order_status_banner.dart';
import '../checkout/widgets/address_form_sheet.dart';

/// Phase 2 · Screen 1 — Order Details (reference 8.png, panel 1).
class OrderDetailsScreen extends StatelessWidget {
  final String orderId;
  const OrderDetailsScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().byId(orderId);
    if (order == null) {
      return const NexstyloPageScaffold(
        header: HeaderIcons.supportBag,
        children: [
          SizedBox(height: 80),
          EmptyStateWidget(
            icon: Icons.receipt_long_outlined,
            title: 'Order not found',
            message: 'We could not find this order.',
          ),
        ],
      );
    }
    final er = context.watch<ExchangeReturnProvider>();
    final tracking = mockTrackingFor(order);
    final eligibility = er.orderEligibility(order);
    final requests = er.requestsForOrder(order.id);

    return NexstyloPageScaffold(
      header: HeaderIcons.supportBag,
      bottom: _actions(context, order, eligibility),
      children: [
        const ScreenHeading(
          title: 'Order Details',
          subtitle: "Here's everything about your order",
        ),
        const SizedBox(height: 16),
        OrderStatusBanner(
          order: order,
          expectedDelivery: tracking.expectedDelivery,
        ),
        const SizedBox(height: 12),
        _infoCard(order),
        const SizedBox(height: 20),
        Text(
          'Order Items (${order.items.length})',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        for (final item in order.items) ...[
          OrderItemCard(
            item: item,
            inlineQuantity: true,
            showChevron: true,
            thumbWidth: 72,
            thumbHeight: 72,
            onTap: () {
              final product = productById(item.productId);
              if (product != null) {
                Navigator.pushNamed(
                  context,
                  AppRoutes.productDetails,
                  arguments: product,
                );
              }
            },
          ),
          const SizedBox(height: 14),
        ],
        const Divider(height: 16),
        const SizedBox(height: 8),
        AddressSummary(
          title: 'Delivery Address',
          address: order.address,
          showEdit: true,
          onEdit: () => _editAddress(context, order),
        ),
        const SizedBox(height: 16),
        const Divider(height: 1),
        const SizedBox(height: 14),
        _payment(order),
        if (requests.isNotEmpty) ...[
          const SizedBox(height: 16),
          InformationBanner(
            icon: Icons.sync_rounded,
            tone: BannerTone.blue,
            title:
                '${requests.length} exchange / return '
                'request${requests.length == 1 ? '' : 's'} for this order',
            subtitle: 'Latest: ${requests.first.status.label}',
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => requests.length == 1
                ? OrderNavigation.openRequest(context, requests.first)
                : Navigator.pushNamed(context, AppRoutes.myExchangesReturns),
          ),
        ],
      ],
    );
  }

  Widget _infoCard(Order order) {
    return DetailsCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 11,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Order ID',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '#${order.id}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    CopyIdButton(value: order.id, label: 'Order ID'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Order Placed',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    DateFormatter.dateTime(order.placedAt),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _payment(Order order) {
    final isCod = order.paymentLabel == 'COD';
    final label = order.paymentLabel.toLowerCase();
    final IconData icon = isCod
        ? Icons.payments_outlined
        : label.contains('upi')
        ? Icons.qr_code_2_rounded
        : label.contains('card')
        ? Icons.credit_card_rounded
        : label.contains('net')
        ? Icons.account_balance_rounded
        : Icons.account_balance_wallet_outlined;

    final (String status, Color fg, Color bg) = switch (order.status) {
      _ when order.paymentFailed => (
        'Payment Failed',
        AppColors.discountRed,
        AppColors.lightPink,
      ),
      OrderStatus.cancelled => (
        order.refundStatus == null ? 'Cancelled' : 'Refunded',
        AppColors.discountRed,
        AppColors.lightPink,
      ),
      OrderStatus.delivered => (
        'Paid',
        AppColors.successGreen,
        AppColors.lightGreen,
      ),
      _ when isCod => (
        'Pay on Delivery',
        AppColors.secondaryText,
        AppColors.lightGrey,
      ),
      _ => ('Paid', AppColors.successGreen, AppColors.lightGreen),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payment Information',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AppColors.lightGrey,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isCod
                        ? 'Cash on Delivery'
                        : order.paymentFailed
                        ? '${order.paymentLabel} payment failed'
                        : 'Paid via ${order.paymentLabel}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    DateFormatter.dateTime(order.placedAt),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyFormatter.fromPaise(order.price.totalPayableP),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                RequestStatusBadge(label: status, color: fg, background: bg),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Demo payment record — no real transaction was processed.',
          style: TextStyle(fontSize: 11.5, color: AppColors.secondaryText),
        ),
      ],
    );
  }

  Widget _actions(BuildContext context, Order order, Eligibility eligibility) {
    // Cancelled: open the cancellation summary (Cancellation Successful).
    if (order.status == OrderStatus.cancelled) {
      return SizedBox(
        height: 50,
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => Navigator.pushNamed(
            context,
            AppRoutes.cancellationDetails,
            arguments: order.id,
          ),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
          icon: const Icon(Icons.description_outlined, size: 20),
          label: const Text('View Cancellation Details'),
        ),
      );
    }

    final canExchange = eligibility == Eligibility.eligible;
    final Widget primary = order.canRetryPayment
        ? _button(
            filled: true,
            icon: Icons.refresh_rounded,
            label: 'Retry Payment',
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.paymentFailed,
              arguments: order.id,
            ),
          )
        : _button(
            filled: true,
            icon: Icons.location_on_outlined,
            label: 'Track Order',
            onPressed: () => OrderNavigation.trackOrder(context, order.id),
          );
    final Widget secondary = order.canCancel
        ? _button(
            icon: Icons.cancel_outlined,
            label: 'Cancel Order',
            danger: true,
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.cancelOrder,
              arguments: order.id,
            ),
          )
        : _button(
            icon: Icons.sync_rounded,
            label: 'Exchange / Return',
            onPressed: canExchange
                ? () => _chooseReturnOrExchange(context, order)
                : null,
          );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!canExchange && !order.canCancel)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              eligibility.message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.secondaryText,
              ),
            ),
          ),
        Row(
          children: [
            Expanded(child: primary),
            const SizedBox(width: 10),
            Expanded(child: secondary),
          ],
        ),
      ],
    );
  }

  Widget _button({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    bool filled = false,
    bool danger = false,
  }) {
    const text = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);
    final child = FittedBox(child: Text(label));
    return SizedBox(
      height: 50,
      child: filled
          ? ElevatedButton.icon(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 50),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: text,
              ),
              icon: Icon(icon, size: 20),
              label: child,
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 50),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                foregroundColor: danger ? AppColors.discountRed : null,
                side: BorderSide(
                  color: onPressed == null
                      ? AppColors.border
                      : danger
                      ? AppColors.discountRed
                      : AppColors.primaryBlack,
                ),
                textStyle: text,
              ),
              icon: Icon(icon, size: 20),
              label: child,
            ),
    );
  }

  /// Return (single-page Return Request) or Exchange (existing workflow).
  Future<void> _chooseReturnOrExchange(BuildContext context, Order order) {
    final er = context.read<ExchangeReturnProvider>();
    final returnable = order.items
        .where((i) => er.isItemEligible(order, i))
        .toList();
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Exchange or Return',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Eligible within ${ReturnPolicy.windowDays} days of delivery.',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.secondaryText,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.swap_horiz_rounded),
                title: const Text(
                  'Exchange for another size',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Pick items, size and pickup address'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(sheet);
                  OrderNavigation.startExchangeReturn(context, order);
                },
              ),
              const Divider(height: 8),
              for (final item in returnable)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.assignment_return_outlined),
                  title: Text(
                    'Return ${item.name}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('${item.color} · Size ${item.size} · refund'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.pop(sheet);
                    Navigator.pushNamed(
                      context,
                      AppRoutes.returnRequest,
                      arguments: ReturnRequestArgs(
                        orderId: order.id,
                        lineKey: item.lineKey,
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editAddress(BuildContext context, Order order) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!order.status.canEditAddress) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              order.status == OrderStatus.cancelled
                  ? 'This order was cancelled'
                  : 'The address can no longer be changed — this order is '
                        '${order.status.label.toLowerCase()}',
            ),
          ),
        );
      return;
    }
    final orders = context.read<OrderProvider>();
    final updated = await showAddressFormSheet(context, initial: order.address);
    if (updated == null) return;
    final ok = await orders.updateOrderAddress(order.id, updated);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'Delivery address updated' : 'Address could not be updated',
          ),
        ),
      );
  }
}
