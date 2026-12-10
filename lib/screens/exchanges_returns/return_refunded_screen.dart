import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/routes/order_navigation.dart';
import '../../models/request_status_model.dart';
import '../../providers/exchange_return_provider.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/common/success_header.dart';
import '../../widgets/exchanges_returns/refund_details_card.dart';
import '../../widgets/exchanges_returns/request_summary_card.dart';
import 'exchange_completed_screen.dart';
import 'request_not_found.dart';

/// Phase 2 · Screen 10 — Return Refunded (reference 10.png, panel 3).
/// The refund is simulated; no money is moved.
class ReturnRefundedScreen extends StatelessWidget {
  final String requestId;
  const ReturnRefundedScreen({super.key, required this.requestId});

  @override
  Widget build(BuildContext context) {
    final r = context.watch<ExchangeReturnProvider>().byId(requestId);
    if (r == null || r.isExchange) return const RequestNotFoundScreen();
    if (r.status != RequestStatus.refunded || r.refund == null) {
      return RequestInProgressScreen(requestId: r.id, what: 'return');
    }

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBellBag,
      children: [
        const SuccessHeader(
          title: 'Return Refunded!',
          message:
              'Your return has been completed and the refund has been '
              'processed.',
        ),
        const SizedBox(height: 12),
        RequestIdDateCard(
          request: r,
          dateLabel: 'Refunded On',
          date: r.refund!.refundedAt,
        ),
        const SizedBox(height: 12),
        DetailsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Returned Item',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              for (final item in r.items) ...[
                RequestProductTile.fromRequestItem(item),
                if (item != r.items.last) const Divider(height: 24),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        RefundDetailsCard(refund: r.refund!),
        const SizedBox(height: 12),
        NeedHelpRow(onTap: () => AppDialogs.support(context, reference: r.id)),
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'View Return Details',
          onPressed: () => Navigator.pushNamed(
            context,
            AppRoutes.exchangeStatus,
            arguments: r.id,
          ),
        ),
        const SizedBox(height: 12),
        SecondaryButton(
          label: 'Continue Shopping',
          onPressed: () => OrderNavigation.continueShopping(context),
        ),
        const SizedBox(height: 4),
        const Center(
          child: Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Demo app · refunds are simulated',
              style: TextStyle(fontSize: 11.5, color: AppColors.secondaryText),
            ),
          ),
        ),
      ],
    );
  }
}
