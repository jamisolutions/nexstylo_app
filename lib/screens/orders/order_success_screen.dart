import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/routes/order_navigation.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/order_model.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/orders/order_item_card.dart';
import '../../widgets/orders/order_progress_timeline.dart';

/// Screen 5 — Order Placed Successfully (reference 6.png).
class OrderSuccessScreen extends StatelessWidget {
  final Order order;
  const OrderSuccessScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final window = DateFormatter.estimate(order.placedAt);
    final isCod = order.paymentLabel == 'COD';

    return Scaffold(
      appBar: NexstyloAppBar(
        showNeedHelp: true,
        onNeedHelp: () => Navigator.pushNamed(context, AppRoutes.helpSupport),
      ),
      bottomNavigationBar: NexstyloBottomNavigation.orders(context),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.screenPadding,
            12,
            AppSizes.screenPadding,
            24,
          ),
          children: [
            _SuccessBanner(order: order),
            const SizedBox(height: 16),
            _summaryRow(window, isCod),
            const SizedBox(height: 16),
            _addressCard(context),
            const SizedBox(height: 16),
            _itemsCard(context),
            const SizedBox(height: 16),
            OrderProgressTimeline(order: order),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Track Order',
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: () => _trackOrder(context),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _orderDetails(context),
                    icon: const Icon(Icons.description_outlined, size: 18),
                    label: const Text('View Details'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.popUntil(
                      context,
                      ModalRoute.withName(AppRoutes.shop),
                    ),
                    icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                    label: const Text('Continue Shopping'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(DeliveryWindow window, bool isCod) {
    return Row(
      children: [
        _summaryCell(
          Icons.calendar_today_rounded,
          'Estimated Delivery',
          window.range,
        ),
        _divider(),
        _summaryCell(
          Icons.credit_card_rounded,
          'Payment Method',
          order.paymentLabel,
        ),
        _divider(),
        _summaryCell(
          Icons.currency_rupee_rounded,
          isCod ? 'Total Payable' : 'Total Paid',
          CurrencyFormatter.fromPaise(order.price.totalPayableP),
        ),
      ],
    );
  }

  Widget _summaryCell(IconData icon, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppColors.lightGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: AppColors.successGreen),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 44, color: AppColors.border);

  Widget _addressCard(BuildContext context) {
    final a = order.address;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Delivery Address',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () =>
                    AppDialogs.comingSoon(context, feature: 'Edit address'),
                child: const Text(
                  'Edit',
                  style: TextStyle(
                    decoration: TextDecoration.underline,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            a.name,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            '${a.formatted}\n${a.phone}',
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemsCard(BuildContext context) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Order Items (${order.items.length})',
            actionLabel: 'View All',
            onAction: () => _orderDetails(context),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < order.items.length; i++) ...[
            OrderItemCard(item: order.items[i], showChevron: true),
            if (i != order.items.length - 1) const Divider(height: 24),
          ],
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  void _trackOrder(BuildContext context) =>
      OrderNavigation.trackOrder(context, order.id);

  void _orderDetails(BuildContext context) =>
      OrderNavigation.orderDetails(context, order.id);
}

class _SuccessBanner extends StatelessWidget {
  final Order order;
  const _SuccessBanner({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              ..._confetti(),
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.successGreen,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: AppColors.white,
                  size: 36,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Order Placed Successfully!',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Thank you for shopping with Nexstylo 💗',
            style: TextStyle(fontSize: 14, color: AppColors.primaryText),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Order ID: #${order.id}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: order.id));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('Order ID copied to clipboard'),
                        ),
                      );
                  }
                },
                child: const Icon(Icons.copy_rounded, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _confetti() {
    const dots = [
      [-70.0, -6.0, AppColors.ratingYellow],
      [-52.0, 18.0, AppColors.discountRed],
      [-40.0, -22.0, Color(0xFF2EC4B6)],
      [58.0, -10.0, AppColors.ratingYellow],
      [46.0, 20.0, Color(0xFF2EC4B6)],
      [70.0, -2.0, AppColors.discountRed],
    ];
    return dots
        .map(
          (d) => Positioned(
            left: 20 + (d[0] as double) + 10,
            top: 24 + (d[1] as double),
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: d[2] as Color,
                shape: BoxShape.circle,
              ),
            ),
          ),
        )
        .toList();
  }
}
