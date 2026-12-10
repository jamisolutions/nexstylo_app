import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/address_model.dart';
import '../../models/order_model.dart';
import '../../models/request_status_model.dart';
import '../../providers/checkout_provider.dart';
import '../../providers/exchange_return_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/information_banner.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/exchanges_returns/draft_guard.dart';
import '../../widgets/exchanges_returns/exchange_return_stepper.dart';
import '../../widgets/exchanges_returns/reason_selection_tile.dart';
import '../../widgets/exchanges_returns/request_summary_card.dart';
import '../../widgets/orders/address_summary.dart';
import '../checkout/widgets/address_form_sheet.dart';
import '../payment/phonepe_checkout_screen.dart';
import 'exchange_return_select_screen.dart' show showStepError;

/// Phase 2 · Screen 6 — Review & Submit (reference 9.png, panel 3).
/// Step 4 of 4. Edit actions jump back to the owning step; the draft keeps
/// every entered value.
class ExchangeReturnReviewScreen extends StatelessWidget {
  final String orderId;
  const ExchangeReturnReviewScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().byId(orderId);
    final er = context.watch<ExchangeReturnProvider>();
    final missing = missingDraftScreen(context, er, order);
    if (missing != null) return missing;

    final draft = er.draft!;
    final items = er.selectedItems(order!);
    final isExchange = draft.type == RequestType.exchange;
    final multi = items.length > 1;

    String perItem(String Function(OrderItem i) f) =>
        items.map((i) => multi ? '${i.name}: ${f(i)}' : f(i)).join('\n');

    void editStep(String route) =>
        Navigator.popUntil(context, ModalRoute.withName(route));

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBag,
      bottom: PrimaryButton(
        label: 'Submit Request',
        loading: er.isSubmitting,
        onPressed: er.isSubmitting ? null : () => _submit(context, order),
      ),
      children: [
        const ScreenHeading(
          title: 'Exchange / Return',
          subtitle: 'Review your request before submitting',
        ),
        const SizedBox(height: 18),
        const ExchangeReturnStepper(currentStep: 3),
        const SizedBox(height: 20),
        DetailsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Request Summary',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextLinkAction(
                    label: 'Edit',
                    onTap: () => editStep(AppRoutes.exchangeSelect),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final item in items) ...[
                RequestProductTile(
                  item: item,
                  quantity: draft.quantities[item.lineKey] ?? 1,
                ),
                const SizedBox(height: 12),
              ],
              const Divider(height: 8),
              RequestDetailRow(
                label: 'Reason',
                value: perItem((i) => draft.reasons[i.lineKey]?.label ?? '—'),
                onEdit: () => editStep(AppRoutes.exchangeReason),
              ),
              RequestDetailRow(
                label: 'Details',
                value: draft.details.trim().isEmpty
                    ? 'No additional details'
                    : draft.details.trim(),
                onEdit: () => editStep(AppRoutes.exchangeDetails),
              ),
              RequestDetailRow(
                label: 'Resolution',
                value: draft.type?.label ?? '—',
                onEdit: () => editStep(AppRoutes.exchangeDetails),
              ),
              if (isExchange)
                RequestDetailRow(
                  label: 'Exchange Size',
                  value: perItem((i) => draft.sizes[i.lineKey] ?? '—'),
                  onEdit: () => editStep(AppRoutes.exchangeSelect),
                ),
              RequestDetailRow(
                label: 'Photos',
                value: draft.photos.isEmpty
                    ? 'No photos attached'
                    : '${draft.photos.length} photo'
                          '${draft.photos.length == 1 ? '' : 's'} attached',
                onEdit: () => editStep(AppRoutes.exchangeDetails),
              ),
              if (!isExchange)
                RequestDetailRow(
                  label: 'Est. Refund',
                  value:
                      '${CurrencyFormatter.fromPaise(context.read<ExchangeReturnProvider>().remote ? order.price.totalPayableP : ExchangeReturnProvider.allocateRefundP(order, draft.quantities))}'
                      ' to original payment method'
                      '${context.read<ExchangeReturnProvider>().remote ? '' : ' (simulated)'}',
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        DetailsCard(
          child: AddressSummary(
            title: 'Pickup Address',
            address: draft.pickupAddress ?? order.address,
            headingAbove: true,
            showEdit: true,
            onEdit: () => _pickAddress(context, draft.pickupAddress),
          ),
        ),
        const SizedBox(height: 14),
        InformationBanner(
          icon: Icons.info_outline_rounded,
          tone: BannerTone.blue,
          emphasizeTitle: false,
          title:
              'Our pickup partner will contact you within 24 hours to '
              'schedule a pickup.${context.read<ExchangeReturnProvider>().remote ? '' : ' (Demo — no real pickup is booked.)'}',
        ),
      ],
    );
  }

  Future<void> _submit(BuildContext context, Order order) async {
    final er = context.read<ExchangeReturnProvider>();
    final error = er.validateAll(order);
    if (error != null) {
      showStepError(context, error);
      return;
    }
    try {
      final request = await er.submit(order);
      if (!context.mounted) return;
      final payUrl = er.pendingPaymentUrl;
      if (er.remote && payUrl != null) {
        // The replacement costs more: pay the difference on PhonePe first.
        await Navigator.push<String?>(
          context,
          MaterialPageRoute(
            builder: (_) => PhonePeCheckoutScreen(redirectUrl: payUrl),
          ),
        );
        er.pendingPaymentUrl = null;
        await er.refresh();
        if (!context.mounted) return;
      }
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.exchangeSuccess,
        (r) => !AppRoutes.exchangeDraftSteps.contains(r.settings.name),
        arguments: request.id,
      );
    } on StateError catch (e) {
      if (context.mounted) showStepError(context, e.message);
    }
  }

  /// Choose the pickup address from saved addresses (or add a new one via
  /// the existing address form).
  Future<void> _pickAddress(BuildContext context, Address? current) async {
    final er = context.read<ExchangeReturnProvider>();
    final checkout = context.read<CheckoutProvider>();
    final chosen = await showModalBottomSheet<Address>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select Pickup Address',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final a in checkout.addresses)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        onTap: () => Navigator.pop(sheetContext, a),
                        leading: RadioDot(selected: current?.id == a.id),
                        title: Text(
                          '${a.name} · ${a.type}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          a.singleLine,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final created = await showAddressFormSheet(sheetContext);
                  if (created != null && sheetContext.mounted) {
                    if (!checkout.remote) checkout.addAddress(created);
                    Navigator.pop(sheetContext, created);
                  }
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add New Address'),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) er.setPickupAddress(chosen);
  }
}
