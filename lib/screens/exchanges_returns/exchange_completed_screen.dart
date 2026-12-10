import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/routes/order_navigation.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/exchange_return_model.dart';
import '../../models/request_status_model.dart';
import '../../providers/exchange_return_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/common/success_header.dart';
import '../../widgets/exchanges_returns/request_status_badge.dart';
import '../../widgets/exchanges_returns/request_summary_card.dart';
import 'request_not_found.dart';

/// Two-column "Request ID | date" card used on completion screens.
class RequestIdDateCard extends StatelessWidget {
  final ExchangeReturnRequest request;
  final String dateLabel;
  final DateTime date;

  const RequestIdDateCard({
    super.key,
    required this.request,
    required this.dateLabel,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    return DetailsCard(
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: LabeledValue(
                label: 'Request ID',
                value: '#${request.id}',
                trailing: CopyIdButton(value: request.id, label: 'Request ID'),
              ),
            ),
            Container(
              width: 1,
              color: AppColors.border,
              margin: const EdgeInsets.symmetric(horizontal: 12),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  dateLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormatter.fullDate(date),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Phase 2 · Screen 9 — Exchange Completed (reference 10.png, panel 2).
/// Only shown for requests explicitly marked completed in mock state.
class ExchangeCompletedScreen extends StatelessWidget {
  final String requestId;
  const ExchangeCompletedScreen({super.key, required this.requestId});

  @override
  Widget build(BuildContext context) {
    final r = context.watch<ExchangeReturnProvider>().byId(requestId);
    if (r == null || !r.isExchange) return const RequestNotFoundScreen();
    if (r.status != RequestStatus.exchangeCompleted) {
      return RequestInProgressScreen(requestId: r.id, what: 'exchange');
    }
    final completedAt = r.completion?.completedAt ?? r.statusDate;
    final orderExists = context.watch<OrderProvider>().byId(r.orderId) != null;

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBellBag,
      children: [
        const SuccessHeader(
          title: 'Exchange Completed!',
          message:
              'Your exchange has been completed successfully.\n'
              'We hope you love your new item!',
        ),
        const SizedBox(height: 12),
        RequestIdDateCard(
          request: r,
          dateLabel: 'Completed On',
          date: completedAt,
        ),
        const SizedBox(height: 12),
        DetailsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Exchanged Item',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              for (final item in r.items) ...[
                RequestProductTile(item: item.item, quantity: item.quantity),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Center(
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.lightGrey,
                      child: Icon(
                        Icons.sync_rounded,
                        size: 18,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ),
                ),
                const Text(
                  'New Item',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.successGreen,
                  ),
                ),
                const SizedBox(height: 6),
                RequestProductTile(
                  item: item.item,
                  quantity: item.quantity,
                  colorOverride: item.replacement?.color,
                  sizeOverride: item.replacement?.size,
                ),
                if (item != r.items.last) const Divider(height: 28),
              ],
            ],
          ),
        ),
        if (r.completion != null) ...[
          const SizedBox(height: 12),
          DetailsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Delivery Details',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    RequestStatusBadge(
                      label: 'Delivered',
                      icon: Icons.check_circle_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.local_shipping_rounded,
                      color: AppColors.successGreen,
                      size: 26,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _kv(
                        'Delivered On',
                        DateFormatter.dateTime(r.completion!.deliveredAt),
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 40),
                  child: Divider(height: 22),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 40),
                  child: Row(
                    children: [
                      Expanded(
                        child: _kv(
                          'Courier Partner',
                          r.completion!.courierPartner,
                        ),
                      ),
                      Expanded(
                        child: _kv('Tracking ID', r.completion!.trackingId),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'View Order Details',
          onPressed: orderExists
              ? () => Navigator.pushNamed(
                  context,
                  AppRoutes.orderDetails,
                  arguments: r.orderId,
                )
              : null,
        ),
        const SizedBox(height: 12),
        SecondaryButton(
          label: 'Continue Shopping',
          onPressed: () => OrderNavigation.continueShopping(context),
        ),
      ],
    );
  }

  Widget _kv(String k, String v) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        k,
        style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
      ),
      const SizedBox(height: 3),
      Text(v, style: const TextStyle(fontSize: 13.5)),
    ],
  );
}

/// Shown when a completion screen is opened for a request that is still in
/// progress — redirects to the status tracker instead of faking completion.
class RequestInProgressScreen extends StatelessWidget {
  final String requestId;
  final String what;
  const RequestInProgressScreen({
    super.key,
    required this.requestId,
    required this.what,
  });

  @override
  Widget build(BuildContext context) {
    return NexstyloPageScaffold(
      header: HeaderIcons.searchBellBag,
      children: [
        const SizedBox(height: 60),
        const Icon(
          Icons.hourglass_top_rounded,
          size: 48,
          color: AppColors.secondaryText,
        ),
        const SizedBox(height: 16),
        Text(
          'This $what is still in progress',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 20),
        PrimaryButton(
          label: 'View Status',
          onPressed: () => Navigator.pushReplacementNamed(
            context,
            AppRoutes.exchangeStatus,
            arguments: requestId,
          ),
        ),
      ],
    );
  }
}
