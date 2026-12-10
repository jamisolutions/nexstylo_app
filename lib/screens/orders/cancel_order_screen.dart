import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/order_reasons.dart';
import '../../models/order_model.dart';
import '../../providers/order_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/orders/order_flow_widgets.dart';

/// Cancel Order (reference 27.png). Nothing changes until the customer
/// confirms in the dialog; then the shared order is cancelled and Order
/// Cancelled is shown.
class CancelOrderScreen extends StatefulWidget {
  final String orderId;
  const CancelOrderScreen({super.key, required this.orderId});

  @override
  State<CancelOrderScreen> createState() => _CancelOrderScreenState();
}

class _CancelOrderScreenState extends State<CancelOrderScreen> {
  final _note = TextEditingController();
  int? _reason;
  String? _reasonError;
  String? _noteError;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _cancel(Order order) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final reason = _reason == null ? null : kCancelReasons[_reason!];
    setState(() {
      _reasonError = reason == null ? 'Please select a reason' : null;
      _noteError =
          reason != null && reason.needsNote && _note.text.trim().isEmpty
          ? 'Please tell us the reason'
          : null;
    });
    if (_reasonError != null || _noteError != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_reasonError ?? _noteError!)));
      return;
    }
    final ok = await AppDialogs.confirm(
      context,
      title: 'Cancel Order?',
      message: 'Are you sure you want to cancel this order?',
      cancelLabel: 'Keep Order',
      confirmLabel: 'Yes, Cancel Order',
      destructive: true,
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    final orders = context.read<OrderProvider>();
    final wallet = Provider.of<WalletProvider?>(context, listen: false);
    final navigator = Navigator.of(context);
    final cancelled = await orders.cancelOrder(
      order.id,
      reason: reason!.title,
      note: _note.text,
    );
    if (!mounted) return;
    if (cancelled == null) {
      setState(() => _busy = false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              orders.cancelError ?? 'This order can no longer be cancelled',
            ),
          ),
        );
      return;
    }
    if (orders.remote) unawaited(wallet?.loadFromServer());
    // Wallet payments are credited straight back (simulated).
    if (cancelled.isPaid && cancelled.paymentLabel == 'Wallet') {
      await wallet?.refundOrder(cancelled.price.totalPayableP, cancelled.id);
    }
    navigator.pushReplacementNamed(
      AppRoutes.orderCancelled,
      arguments: cancelled.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().byId(widget.orderId);
    if (order == null) {
      return const NexstyloPageScaffold(
        header: HeaderIcons.searchBag,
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
    final cancellable = order.canCancel;
    final item = order.items.first;

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBag,
      bottom: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: _busy ? null : () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
                child: const Text('Keep Order'),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: cancellable && !_busy ? () => _cancel(order) : null,
                style: ElevatedButton.styleFrom(minimumSize: const Size(0, 50)),
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.white,
                        ),
                      )
                    : const Text('Cancel Order'),
              ),
            ),
          ),
        ],
      ),
      children: [
        const ScreenHeading(
          title: 'Cancel Order',
          subtitle:
              "We're sorry to see you go. Please tell us the reason for "
              'cancelling this order.',
        ),
        const SizedBox(height: 16),
        OrderLineSummary(
          item: item,
          trailing: SummaryMeta([
            ('Qty: ${order.totalQuantity}', false),
            ('', false),
            ('Order ID', false),
            ('#${order.id}', true),
            (DateFormatter.dateTime(order.placedAt), false),
          ]),
        ),
        if (order.items.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '+ ${order.items.length - 1} more item'
              '${order.items.length == 2 ? '' : 's'} in this order will '
              'also be cancelled',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.secondaryText,
              ),
            ),
          ),
        const SizedBox(height: 20),
        if (!cancellable) ...[
          ToneCard.pink(
            icon: Icons.info_outline_rounded,
            title: order.status == OrderStatus.cancelled
                ? 'Order already cancelled'
                : 'This order can no longer be cancelled',
            body: order.status == OrderStatus.cancelled
                ? 'This order was cancelled'
                      '${order.cancelledAt == null ? '' : ' on ${DateFormatter.dateTime(order.cancelledAt!)}'}.'
                : 'It is ${order.status.label.toLowerCase()}. You can '
                      'request a return once it is delivered.',
          ),
        ] else ...[
          const FlowSectionTitle(
            'Why are you cancelling?',
            subtitle: 'Your feedback helps us improve.',
          ),
          for (var i = 0; i < kCancelReasons.length; i++)
            IconReasonTile(
              icon: kCancelReasons[i].icon,
              title: kCancelReasons[i].title,
              description: kCancelReasons[i].description,
              selected: _reason == i,
              onTap: () => setState(() {
                _reason = i;
                _reasonError = null;
                _noteError = null;
              }),
            ),
          if (_reasonError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _reasonError!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.discountRed,
                ),
              ),
            ),
          const SizedBox(height: 4),
          ReasonNoteField(
            controller: _note,
            errorText: _noteError,
            hint: _reason != null && kCancelReasons[_reason!].needsNote
                ? 'Tell us the reason (required)'
                : 'Tell us more (optional)',
          ),
          const SizedBox(height: 8),
          Text(
            order.isPaid
                ? 'Paid orders are refunded to the original payment method '
                      'within 3–5 business days after cancellation (demo).'
                : 'No payment was taken for this order, so no refund is '
                      'needed.',
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ],
    );
  }
}
