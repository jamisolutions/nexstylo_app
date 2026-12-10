import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/routes/order_navigation.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/mock_products.dart';
import '../../data/mock_tracking_data.dart';
import '../../models/order_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/category_chip.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/product_image.dart';
import '../../widgets/orders/order_status_badge.dart';

/// Screen 6 — My Orders (reference 7.png).
class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    final orders = context.read<OrderProvider>();
    if (orders.remote) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => orders.loadFromServer(),
      );
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderProvider>();
    final visible = orders.visibleOrders;

    return Scaffold(
      appBar: NexstyloAppBar(
        showSearch: true,
        showNotification: true,
        showBag: true,
        onSearch: () => FocusScope.of(context).requestFocus(FocusNode()),
      ),
      bottomNavigationBar: NexstyloBottomNavigation.orders(context),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.screenPadding,
                12,
                AppSizes.screenPadding,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'My Orders',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () => Navigator.pushNamed(
                              context,
                              AppRoutes.myExchangesReturns,
                            ),
                            icon: const Icon(Icons.sync_alt_rounded, size: 18),
                            label: const Text(
                              'Exchanges & Returns',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primaryText,
                              textStyle: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Track, manage and get help with your orders',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _FilterChips(orders: orders),
                  const SizedBox(height: 12),
                  _SearchBar(controller: _search, orders: orders),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            Expanded(
              child: orders.remote && orders.loading && !orders.loaded
                  ? const Center(child: CircularProgressIndicator())
                  : orders.remote && orders.error != null && !orders.loaded
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(orders.error!),
                          TextButton(
                            onPressed: orders.loadFromServer,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : visible.isEmpty
                  ? _emptyState(context, orders)
                  : RefreshIndicator(
                      onRefresh: orders.loadFromServer,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          AppSizes.screenPadding,
                          8,
                          AppSizes.screenPadding,
                          24,
                        ),
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (_, i) => _OrderCard(order: visible[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context, OrderProvider orders) {
    final searching = orders.search.trim().isNotEmpty;
    final filtered = orders.filter != OrderFilter.all;
    if (searching) {
      return const EmptyStateWidget(
        icon: Icons.search_off_rounded,
        title: 'No results found',
        message: 'We couldn\'t find any orders matching your search.',
      );
    }
    if (filtered) {
      return EmptyStateWidget(
        icon: Icons.inbox_outlined,
        title: 'No ${orders.filter.label.toLowerCase()} orders',
        message: 'You have no orders in this category yet.',
      );
    }
    return EmptyStateWidget(
      icon: Icons.receipt_long_outlined,
      title: 'No orders yet',
      message: 'When you place an order, it will appear here.',
      actionLabel: 'Start Shopping',
      onAction: () =>
          Navigator.popUntil(context, ModalRoute.withName(AppRoutes.shop)),
    );
  }
}

class _FilterChips extends StatelessWidget {
  final OrderProvider orders;
  const _FilterChips({required this.orders});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: OrderFilter.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final f = OrderFilter.values[i];
          return CategoryChip(
            label: '${f.label} (${orders.countFor(f)})',
            selected: orders.filter == f,
            onTap: () => orders.setFilter(f),
          );
        },
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final OrderProvider orders;
  const _SearchBar({required this.controller, required this.orders});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'Search by Order ID, Product or Brand...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              fillColor: AppColors.lightGrey,
            ),
            onChanged: orders.setSearch,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          height: 52,
          child: OutlinedButton.icon(
            onPressed: () => AppDialogs.comingSoon(context, feature: 'Filters'),
            icon: const Icon(Icons.filter_list_rounded, size: 18),
            label: const Text('Filter'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
        ),
      ],
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order ID: #${order.id}',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Placed on ${DateFormatter.fullDate(order.placedAt)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              OrderStatusBadge(status: order.status),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.secondaryText,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _thumbnails(),
              const SizedBox(width: 14),
              Expanded(child: _amountInfo()),
            ],
          ),
          const SizedBox(height: 14),
          _actions(context),
        ],
      ),
    );
  }

  Widget _thumbnails() {
    final imgs = order.items;
    final show = imgs.take(3).toList();
    final extra = imgs.length - show.length;
    return Row(
      children: [
        ...show.map(
          (it) => Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 54,
                height: 62,
                child: Container(
                  color: AppColors.lightGrey,
                  child: ProductImage(assetPath: it.image),
                ),
              ),
            ),
          ),
        ),
        if (extra > 0)
          Container(
            width: 54,
            height: 62,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.lightGrey,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '+$extra\nmore',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.secondaryText,
              ),
            ),
          ),
      ],
    );
  }

  Widget _amountInfo() {
    final deliveryLine = _deliveryLine();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          CurrencyFormatter.fromPaise(order.price.totalPayableP),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          order.paymentFailed
              ? 'Payment failed · ${order.paymentLabel}'
              : 'Paid via ${order.paymentLabel}',
          style: TextStyle(
            fontSize: 12.5,
            color: order.paymentFailed
                ? AppColors.discountRed
                : AppColors.secondaryText,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          deliveryLine.text,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: deliveryLine.color,
          ),
        ),
      ],
    );
  }

  ({String text, Color color}) _deliveryLine() {
    switch (order.status) {
      case OrderStatus.delivered:
        return (
          text: 'Delivered on ${DateFormatter.fullDate(order.deliveredAt!)}',
          color: AppColors.successGreen,
        );
      case OrderStatus.cancelled:
        return (
          text: 'Cancelled on ${DateFormatter.fullDate(order.cancelledAt!)}',
          color: AppColors.secondaryText,
        );
      default:
        final expected = order.rawStatus.isEmpty
            ? mockTrackingFor(order).expectedDelivery
            : null;
        return (
          text: expected == null
              ? order.status.label
              : 'Expected by ${DateFormatter.dayMon(expected)}',
          color: AppColors.successGreen,
        );
    }
  }

  Widget _actions(BuildContext context) {
    switch (order.status) {
      case OrderStatus.delivered:
        return Row(
          children: [
            Expanded(
              child: _outlined('View Details', () => _viewDetails(context)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _outlined(
                'Exchange/Return',
                () => OrderNavigation.startExchangeReturn(context, order),
                icon: Icons.sync_rounded,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: _filled('Buy Again', () => _buyAgain(context))),
          ],
        );
      case OrderStatus.cancelled:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (order.refundStatus != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  order.refundStatus!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
            _outlined(
              'View Details',
              () => _viewDetails(context),
              icon: Icons.description_outlined,
            ),
          ],
        );
      case _ when order.canRetryPayment:
        return Row(
          children: [
            Expanded(
              child: _filled(
                'Retry Payment',
                () => Navigator.pushNamed(
                  context,
                  AppRoutes.paymentFailed,
                  arguments: order.id,
                ),
                icon: Icons.refresh_rounded,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _outlined('View Details', () => _viewDetails(context)),
            ),
          ],
        );
      default:
        return Row(
          children: [
            Expanded(
              flex: 1,
              child: _filled(
                'Track Order',
                () => _track(context),
                icon: Icons.location_on_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 1,
              child: _outlined('View Details', () => _viewDetails(context)),
            ),
          ],
        );
    }
  }

  Widget _filled(String label, VoidCallback onTap, {IconData? icon}) {
    return SizedBox(
      height: 44,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16),
              const SizedBox(width: 5),
            ],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }

  Widget _outlined(String label, VoidCallback onTap, {IconData? icon}) {
    return SizedBox(
      height: 44,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16),
              const SizedBox(width: 5),
            ],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }

  void _buyAgain(BuildContext context) {
    final cart = context.read<CartProvider>();
    var added = 0;
    for (final item in order.items) {
      final product = productById(item.productId);
      if (product != null) {
        cart.add(product, item.color, item.size, quantity: item.quantity);
        added++;
      }
    }
    if (added == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('These products are no longer available')),
      );
      return;
    }
    Navigator.pushNamed(context, AppRoutes.cart);
  }

  void _track(BuildContext context) =>
      OrderNavigation.trackOrder(context, order.id);

  void _viewDetails(BuildContext context) =>
      OrderNavigation.orderDetails(context, order.id);
}
