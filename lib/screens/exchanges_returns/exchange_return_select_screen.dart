import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/mock_products.dart';
import '../../models/order_model.dart';
import '../../models/request_status_model.dart';
import '../../providers/exchange_return_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/information_banner.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/exchanges_returns/exchange_return_stepper.dart';
import '../../widgets/exchanges_returns/exchange_size_section.dart';
import '../../widgets/exchanges_returns/resolution_selector.dart';
import '../../widgets/exchanges_returns/selectable_order_item.dart';

/// Shows a validation message for the exchange / return steps.
void showStepError(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Phase 2 · Screen 3 — Exchange / Return: Select Items
/// (reference 8.png, panel 3). Step 1 of 4.
class ExchangeReturnSelectScreen extends StatefulWidget {
  final String orderId;
  const ExchangeReturnSelectScreen({super.key, required this.orderId});

  @override
  State<ExchangeReturnSelectScreen> createState() =>
      _ExchangeReturnSelectScreenState();
}

class _ExchangeReturnSelectScreenState
    extends State<ExchangeReturnSelectScreen> {
  @override
  void initState() {
    super.initState();
    // Resume / start the draft for deep links that skipped the entry helper.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final order = context.read<OrderProvider>().byId(widget.orderId);
      if (order != null) {
        context.read<ExchangeReturnProvider>().startDraft(order);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().byId(widget.orderId);
    final er = context.watch<ExchangeReturnProvider>();
    final draft = er.draft;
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
    final active = draft != null && draft.orderId == order.id;
    final eligibility = er.orderEligibility(order);
    final selected = active ? er.selectedItems(order) : <OrderItem>[];
    final type = active ? draft.type : null;

    return NexstyloPageScaffold(
      header: HeaderIcons.supportBag,
      bottom: PrimaryButton(
        label: 'Continue',
        onPressed: () => _continue(order),
      ),
      children: [
        const ScreenHeading(
          title: 'Exchange / Return',
          subtitle: "Select items and tell us what's wrong",
        ),
        const SizedBox(height: 18),
        const ExchangeReturnStepper(currentStep: 0),
        const SizedBox(height: 22),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Select Item(s)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              '${selected.length} item${selected.length == 1 ? '' : 's'} '
              'selected',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryText,
              ),
            ),
          ],
        ),
        if (eligibility == Eligibility.eligible && order.deliveredAt != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Exchange / return window open till '
              '${DateFormatter.fullDate(ReturnPolicy.windowEnd(order.deliveredAt!))}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.secondaryText,
              ),
            ),
          ),
        if (eligibility != Eligibility.eligible)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: InformationBanner(
              icon: Icons.info_outline_rounded,
              tone: BannerTone.pink,
              emphasizeTitle: false,
              title: eligibility.message,
            ),
          ),
        const SizedBox(height: 4),
        for (var i = 0; i < order.items.length; i++) ...[
          _itemRow(order, order.items[i], er),
          if (i != order.items.length - 1) const Divider(height: 1),
        ],
        const SizedBox(height: 18),
        const Text(
          'What would you like to do?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        ResolutionSelector(
          value: type,
          onChanged: active ? er.setType : (_) {},
        ),
        const SizedBox(height: 18),
        if (type == RequestType.exchange) ...[
          ExchangeSizeSection(
            items: selected,
            selectedSizes: draft!.sizes,
            onSelect: er.setReplacementSize,
          ),
          const SizedBox(height: 4),
        ],
        if (type == RequestType.returnItem)
          InformationBanner(
            icon: Icons.verified_user_rounded,
            title: 'Easy Returns',
            subtitle: selected.isEmpty
                ? "We'll pick up the item and refund the amount you paid to "
                      'your original payment method.'
                : "We'll pick up the item and refund "
                      '${CurrencyFormatter.fromPaise(ExchangeReturnProvider.allocateRefundP(order, draft!.quantities))}'
                      ' to your original payment method after a quality '
                      'check (simulated).',
          )
        else
          const InformationBanner(
            icon: Icons.verified_user_rounded,
            title: 'Hassle-Free Exchange',
            subtitle:
                "We'll pick up the item and deliver the new one once we "
                'receive it at our warehouse.',
          ),
      ],
    );
  }

  Widget _itemRow(Order order, OrderItem item, ExchangeReturnProvider er) {
    final draft = er.draft;
    final active = draft != null && draft.orderId == order.id;
    final eligible = er.isItemEligible(order, item);
    final remaining = er.remainingQuantity(order, item);
    String? reason;
    if (!eligible) {
      reason = remaining <= 0 ? 'Request already raised' : 'Not eligible';
    }
    return SelectableOrderItem(
      item: item,
      selected: active && draft.isSelected(item.lineKey),
      enabled: active && eligible,
      disabledReason: reason,
      selectedQuantity: active ? (draft.quantities[item.lineKey] ?? 1) : 1,
      maxQuantity: remaining,
      onToggle: () => er.toggleItem(order, item),
      onQuantityChanged: (q) => er.setItemQuantity(order, item, q),
      onOpen: () {
        final product = productById(item.productId);
        if (product != null) {
          Navigator.pushNamed(
            context,
            AppRoutes.productDetails,
            arguments: product,
          );
        }
      },
    );
  }

  void _continue(Order order) {
    final error = context.read<ExchangeReturnProvider>().validateSelection(
      order,
    );
    if (error != null) {
      showStepError(context, error);
      return;
    }
    Navigator.pushNamed(context, AppRoutes.exchangeReason, arguments: order.id);
  }
}
