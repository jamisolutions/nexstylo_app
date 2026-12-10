import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_nav.dart';
import '../../core/routes/app_routes.dart';
import '../../data/order_reasons.dart';
import '../../models/order_model.dart';
import '../../providers/order_provider.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/orders/order_flow_widgets.dart';

/// Order Cancelled (reference 25.png) — shown right after the customer
/// confirms on Cancel Order. Everything comes from the shared order.
class OrderCancelledScreen extends StatefulWidget {
  final String orderId;
  const OrderCancelledScreen({super.key, required this.orderId});

  @override
  State<OrderCancelledScreen> createState() => _OrderCancelledScreenState();
}

class _OrderCancelledScreenState extends State<OrderCancelledScreen> {
  String? _feedback;

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().byId(widget.orderId);
    if (order == null || order.status != OrderStatus.cancelled) {
      return NexstyloPageScaffold(
        header: HeaderIcons.searchBag,
        children: [
          const SizedBox(height: 80),
          EmptyStateWidget(
            icon: Icons.receipt_long_outlined,
            title: order == null ? 'Order not found' : 'Order not cancelled',
            message: order == null
                ? 'We could not find this order.'
                : 'This order is still ${order.status.label.toLowerCase()}.',
          ),
        ],
      );
    }
    _feedback ??= cancelFeedbackFor(order.cancelReason);
    final (refundTitle, refundBody) = refundInfoFor(order);
    final note = order.cancelNote ?? '';

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBag,
      children: [
        const StatusHero(success: false),
        const StatusTitle(
          title: 'Order Cancelled',
          message:
              "Your order has been cancelled successfully. We're sorry to see "
              "you go. You can place a new order whenever you're ready!",
        ),
        const SizedBox(height: 18),
        CancelledOrderMeta(order: order),
        const SizedBox(height: 12),
        OrderLineSummary(
          item: order.items.first,
          mrpOnRight: true,
          trailing: SummaryMeta([('Qty: ${order.totalQuantity}', false)]),
        ),
        if (order.items.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '+ ${order.items.length - 1} more item'
              '${order.items.length == 2 ? '' : 's'} cancelled',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.secondaryText,
              ),
            ),
          ),
        const SizedBox(height: 12),
        ToneCard.pink(
          icon: Icons.error_outline_rounded,
          title: 'Cancellation Reason',
          body:
              'You cancelled this order.\n'
              '“${order.cancelReason ?? 'Not specified'}”'
              '${note.isEmpty ? '' : '\n$note'}',
        ),
        const SizedBox(height: 12),
        ToneCard.green(
          icon: Icons.credit_score_outlined,
          title: refundTitle,
          body: refundBody,
        ),
        const SizedBox(height: 20),
        const FlowSectionTitle(
          'Help us improve',
          subtitle: 'Could you tell us why you cancelled this order?',
        ),
        _FeedbackGrid(
          selected: _feedback!,
          onSelect: (v) {
            setState(() => _feedback = v);
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(content: Text('Thanks for your feedback!')),
              );
          },
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: 'Continue Shopping',
          onPressed: () => AppNav.home(context),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 50,
          child: OutlinedButton(
            onPressed: () => AppNav.openTab(context, AppRoutes.orders),
            child: const Text('View Orders'),
          ),
        ),
        const SizedBox(height: 16),
        Material(
          color: AppColors.lightGrey.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.pushNamed(context, AppRoutes.contactUs),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.headset_mic_outlined, size: 32),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Need Help?',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Our support team is here for you.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text('Contact Support', style: TextStyle(fontSize: 13.5)),
                  Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FeedbackGrid extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;
  const _FeedbackGrid({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = (box.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            for (final option in kCancelFeedbackOptions)
              SizedBox(
                width: w,
                child: Semantics(
                  selected: option == selected,
                  inMutuallyExclusiveGroup: true,
                  button: true,
                  child: Material(
                    color: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: option == selected
                            ? AppColors.primaryBlack
                            : AppColors.border,
                        width: option == selected ? 1.3 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onSelect(option),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            PinkRadio(
                              selected: option == selected,
                              color: AppColors.primaryBlack,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                option,
                                style: const TextStyle(fontSize: 13.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
