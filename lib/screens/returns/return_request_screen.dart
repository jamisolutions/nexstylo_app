import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/mock_seller.dart';
import '../../data/order_reasons.dart';
import '../../models/order_model.dart';
import '../../models/request_status_model.dart';
import '../../providers/exchange_return_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/orders/order_flow_widgets.dart';

@immutable
class ReturnRequestArgs {
  final String orderId;

  /// Order line to return; defaults to the first eligible line.
  final String? lineKey;
  const ReturnRequestArgs({required this.orderId, this.lineKey});
}

/// Return Request (reference 28.png). Saved through the shared
/// [ExchangeReturnProvider], so eligibility (7-day window), duplicate
/// blocking and request history are the same as the exchange flow.
class ReturnRequestScreen extends StatefulWidget {
  final ReturnRequestArgs args;
  const ReturnRequestScreen({super.key, required this.args});

  @override
  State<ReturnRequestScreen> createState() => _ReturnRequestScreenState();
}

class _ReturnRequestScreenState extends State<ReturnRequestScreen> {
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

  OrderItem? _item(Order order, ExchangeReturnProvider er) {
    final key = widget.args.lineKey;
    if (key != null) return order.itemByKey(key);
    for (final i in order.items) {
      if (er.isItemEligible(order, i)) return i;
    }
    return order.items.isEmpty ? null : order.items.first;
  }

  Future<void> _submit(Order order, OrderItem item) async {
    if (_busy) return;
    final er = context.read<ExchangeReturnProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final picked = _reason == null ? null : kReturnReasons[_reason!];
    setState(() {
      _reasonError = picked == null ? 'Please select a reason' : null;
      _noteError =
          picked != null && picked.$1.needsNote && _note.text.trim().isEmpty
          ? 'Please tell us the reason'
          : null;
    });
    if (_reasonError != null || _noteError != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_reasonError ?? _noteError!)));
      return;
    }
    if (!er.isItemEligible(order, item)) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(er.orderEligibility(order).message)),
        );
      return;
    }

    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    // A fresh draft for exactly this line, every remaining unit.
    er.discardDraft();
    er.startDraft(order);
    final draft = er.draft!;
    draft.quantities
      ..clear()
      ..[item.lineKey] = er.remainingQuantity(order, item);
    er.setType(RequestType.returnItem);
    er.setReason(item.lineKey, picked!.$2);
    er.setDetails(_note.text.trim());
    try {
      final request = await er.submit(order);
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Return request submitted')),
        );
      navigator.pushReplacementNamed(
        AppRoutes.exchangeSuccess,
        arguments: request.id,
      );
    } on StateError catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().byId(widget.args.orderId);
    final er = context.watch<ExchangeReturnProvider>();
    final item = order == null ? null : _item(order, er);
    if (order == null || item == null) {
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
    final eligibility = er.orderEligibility(order);
    final eligible = er.isItemEligible(order, item);
    final remaining = er.remainingQuantity(order, item);
    final delivered = order.deliveredAt;

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBag,
      bottom: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.sellerPolicy,
                  arguments: SellerPolicyId.returns,
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const FittedBox(child: Text('View Return Policy')),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: eligible && !_busy
                    ? () => _submit(order, item)
                    : null,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.white,
                        ),
                      )
                    : const FittedBox(child: Text('Submit Return Request')),
              ),
            ),
          ),
        ],
      ),
      children: [
        const ScreenHeading(
          title: 'Return Request',
          subtitle:
              'Not completely satisfied? No worries! Raise a return request '
              "and we'll take care of the rest.",
        ),
        const SizedBox(height: 16),
        OrderLineSummary(
          item: item,
          trailing: SummaryMeta([
            ('Order ID', false),
            ('#${order.id}', true),
            if (delivered != null) ...[
              ('Delivered on', false),
              (DateFormatter.dMonY(delivered), false),
            ],
            ('Qty: ${eligible ? remaining : item.quantity}', false),
          ]),
        ),
        const SizedBox(height: 14),
        if (eligible)
          ToneCard.green(
            icon: Icons.assignment_return_outlined,
            title: 'Eligible for Return',
            body:
                'You can raise a return request within '
                '${ReturnPolicy.windowDays} days of delivery'
                '${delivered == null ? '' : ' (until ${DateFormatter.dMonY(ReturnPolicy.windowEnd(delivered))})'}.',
          )
        else
          ToneCard.pink(
            icon: Icons.block_rounded,
            title: 'Not Eligible for Return',
            body: eligibility == Eligibility.eligible
                ? 'This item already has an exchange / return request.'
                : eligibility.message,
          ),
        const SizedBox(height: 20),
        if (eligible) ...[
          const FlowSectionTitle(
            'Why are you returning this item?',
            subtitle: 'Please select a reason.',
          ),
          for (var i = 0; i < kReturnReasons.length; i++)
            IconReasonTile(
              icon: kReturnReasons[i].$1.icon,
              title: kReturnReasons[i].$1.title,
              description: kReturnReasons[i].$1.description,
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
            hint: _reason != null && kReturnReasons[_reason!].$1.needsNote
                ? 'Tell us the reason (required)'
                : 'Tell us more (optional)',
          ),
          const SizedBox(height: 14),
        ],
        const ToneCard.blue(
          icon: Icons.info_outline_rounded,
          title: 'Quick & Easy Returns',
          body:
              "Once your return is approved, we'll arrange a pickup at your "
              'doorstep.',
        ),
        if (!eligible) ...[
          const SizedBox(height: 14),
          DetailsCard(
            child: Text(
              'Need a different size instead? Exchanges follow the same '
              '${ReturnPolicy.windowDays}-day window.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryText,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
