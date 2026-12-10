import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_nav.dart';
import '../../core/routes/app_routes.dart';
import '../../data/mock_products.dart';
import '../../models/order_model.dart';
import '../../providers/order_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/orders/order_flow_widgets.dart';

/// Cancellation Successful (reference 26.png): the cancellation summary of
/// an order that is already cancelled, opened from Order Details / My
/// Orders. (Order Cancelled is the confirmation shown right after
/// cancelling, so the two never appear for the same action.)
class CancellationSuccessfulScreen extends StatelessWidget {
  final String orderId;
  const CancellationSuccessfulScreen({super.key, required this.orderId});

  void _saveForLater(BuildContext context, Order order) {
    final wishlist = context.read<WishlistProvider>();
    final ids = {
      for (final i in order.items)
        if (productById(i.productId) != null) i.productId,
    };
    final added = ids.where((id) => !wishlist.contains(id)).toList();
    for (final id in added) {
      wishlist.add(id);
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ids.isEmpty
                ? 'This product is no longer available'
                : added.isEmpty
                ? 'Already saved in your wishlist'
                : added.length == 1
                ? 'Saved to your wishlist'
                : '${added.length} items saved to your wishlist',
          ),
          action: SnackBarAction(
            label: 'View',
            onPressed: () => AppNav.openTab(context, AppRoutes.wishlist),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().byId(orderId);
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
    final (refundTitle, refundBody) = refundInfoFor(order);
    final saved = context.watch<WishlistProvider>();
    final allSaved = order.items.every((i) => saved.contains(i.productId));

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBag,
      children: [
        const StatusHero(success: true),
        const StatusTitle(
          title: 'Cancellation Successful',
          message:
              'Your order has been cancelled successfully.\nWe hope to see '
              'you again soon!',
        ),
        const SizedBox(height: 18),
        CancelledOrderMeta(order: order, green: true),
        const SizedBox(height: 10),
        OrderLineSummary(
          item: order.items.first,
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
        if (order.cancelReason != null) ...[
          const SizedBox(height: 8),
          Text(
            'Reason: ${order.cancelReason}'
            '${(order.cancelNote ?? '').isEmpty ? '' : ' — ${order.cancelNote}'}',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.secondaryText,
            ),
          ),
        ],
        const SizedBox(height: 14),
        ToneCard.green(
          icon: Icons.account_balance_wallet_outlined,
          title: refundTitle,
          body: refundBody,
        ),
        const SizedBox(height: 20),
        const FlowSectionTitle("What's Next?"),
        ActionRow(
          plain: true,
          icon: Icons.shopping_cart_outlined,
          title: 'Shop Again',
          subtitle: "Discover new styles you'll love",
          onTap: () => AppNav.home(context),
        ),
        ActionRow(
          plain: true,
          icon: allSaved ? Icons.favorite_rounded : Icons.favorite_border,
          title: allSaved ? 'Saved for Later' : 'Save for Later',
          subtitle: allSaved
              ? 'In your wishlist'
              : 'Add your favourites to wishlist',
          onTap: () => _saveForLater(context, order),
        ),
        ActionRow(
          plain: true,
          icon: Icons.headset_mic_outlined,
          title: 'Need Help?',
          subtitle: 'Our support team is here for you.',
          onTap: () => Navigator.pushNamed(context, AppRoutes.contactUs),
        ),
        const SizedBox(height: 16),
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
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.lightGrey.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Row(
            children: [
              Icon(Icons.card_giftcard_rounded, size: 30),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "We're always improving!",
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Thanks for being a part of the Nexstylo community.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
