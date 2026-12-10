import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/exchange_return_model.dart';
import '../../models/request_status_model.dart';
import '../../providers/exchange_return_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/common/status_timelines.dart';
import '../../widgets/exchanges_returns/request_status_badge.dart';
import '../../widgets/exchanges_returns/request_summary_card.dart';
import '../../widgets/exchanges_returns/request_timeline.dart';
import 'request_not_found.dart';

/// Phase 2 · Screen 8 — Exchange / Return Status (reference 10.png, panel 1).
/// Shows the stored status only; it never advances by being opened.
class ExchangeReturnStatusScreen extends StatelessWidget {
  final String requestId;
  const ExchangeReturnStatusScreen({super.key, required this.requestId});

  @override
  Widget build(BuildContext context) {
    final er = context.watch<ExchangeReturnProvider>();
    final r = er.byId(requestId);
    if (r == null) return const RequestNotFoundScreen();

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBellBag,
      children: [
        const ScreenHeading(
          title: 'Exchange / Return Status',
          subtitle: 'Track the progress of your request',
        ),
        const SizedBox(height: 16),
        _requestBanner(r),
        const SizedBox(height: 20),
        HorizontalStatusTimeline(
          entries: requestHorizontalEntries(r),
          cancelled: r.status == RequestStatus.cancelled,
        ),
        const SizedBox(height: 18),
        _currentStatus(r),
        const SizedBox(height: 12),
        DetailsCard(
          child: Column(
            children: [
              for (var i = 0; i < r.items.length; i++) ...[
                RequestProductTile.fromRequestItem(r.items[i]),
                if (r.items[i].replacement != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 88),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Exchange for: ${r.items[i].replacement!.color}  |  '
                        '${r.items[i].replacement!.size}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                if (i != r.items.length - 1) const Divider(height: 24),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _pickupCard(r),
        const SizedBox(height: 12),
        _whatsNext(r),
        const SizedBox(height: 12),
        NeedHelpRow(onTap: () => AppDialogs.support(context, reference: r.id)),
        if (r.status == RequestStatus.exchangeCompleted ||
            r.status == RequestStatus.refunded) ...[
          const SizedBox(height: 16),
          PrimaryButton(
            label: r.isExchange
                ? 'View Exchange Summary'
                : 'View Refund Details',
            onPressed: () => Navigator.pushNamed(
              context,
              r.isExchange
                  ? AppRoutes.exchangeCompleted
                  : AppRoutes.returnRefunded,
              arguments: r.id,
            ),
          ),
        ],
        // Explicit demo control (debug builds only) to walk a mock request
        // through its lifecycle. Nothing advances automatically.
        if (er.canCancel(r, context.read<OrderProvider>().byId(r.orderId))) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => _cancel(context, er, r),
            child: Text('Cancel ${r.isExchange ? 'Exchange' : 'Return'}'),
          ),
        ],
        if (kDebugMode && !er.remote && !r.status.isFinal) ...[
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: () => er.simulateNextStatus(r.id),
              icon: const Icon(Icons.science_outlined, size: 18),
              label: const Text('Demo: simulate next status update'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.secondaryText,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _cancel(
    BuildContext context,
    ExchangeReturnProvider er,
    ExchangeReturnRequest r,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final order = context.read<OrderProvider>().byId(r.orderId);
    final error = await er.cancelRequest(r.id, orderDbId: order?.dbId ?? '');
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(error ?? 'Your request has been cancelled.')),
      );
  }

  Widget _requestBanner(ExchangeReturnRequest r) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: AppColors.infoBlue,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.assignment_return_outlined,
              size: 18,
              color: AppColors.white,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: LabeledValue(
              label: 'Request ID',
              value: '#${r.id}',
              valueSize: 13.5,
              trailing: CopyIdButton(
                value: r.id,
                label: 'Request ID',
                size: 16,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                requestTypeTitle(r.type),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.secondaryText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormatter.fullDate(r.createdAt),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _currentStatus(ExchangeReturnRequest r) {
    final pickupDate = r.pickup == null
        ? ''
        : ' on ${DateFormatter.dateTime(r.pickup!.scheduledFor)}';
    final (IconData icon, String title, String message) = switch (r.status) {
      RequestStatus.submitted => (
        Icons.receipt_long_outlined,
        'Your request has been submitted',
        "We'll schedule a pickup and notify you within 24 hours.",
      ),
      RequestStatus.pickupScheduled => (
        Icons.event_available_outlined,
        'Pickup scheduled',
        'Our pickup partner will collect the item$pickupDate. Keep it '
            'ready with tags intact.',
      ),
      RequestStatus.pickedUp => (
        Icons.local_shipping_outlined,
        'Your item has been picked up',
        'It is on its way to our warehouse for inspection.',
      ),
      RequestStatus.underReview => (
        Icons.fact_check_outlined,
        'Your item is under review',
        "We have received your item and our team is inspecting it. We will "
            "notify you once it's approved.",
      ),
      RequestStatus.exchangeCompleted => (
        Icons.check_circle_outline_rounded,
        'Exchange completed',
        'Your replacement item has been delivered.',
      ),
      RequestStatus.refunded => (
        Icons.check_circle_outline_rounded,
        'Refund processed (simulated)',
        '${CurrencyFormatter.fromPaise(r.refund?.amountP ?? r.refundableP)} '
            'marked as refunded to your original payment method. No real '
            'money was transferred.',
      ),
      RequestStatus.cancelled => (
        Icons.cancel_outlined,
        'This request was cancelled',
        'Cancelled on ${DateFormatter.fullDate(r.statusDate)}. The items are '
            'no longer covered by this request.',
      ),
    };
    final cancelled = r.status == RequestStatus.cancelled;
    final accent = cancelled ? AppColors.discountRed : AppColors.successGreen;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cancelled ? AppColors.lightPink : AppColors.lightGreen,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(fontSize: 12.5, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pickupCard(ExchangeReturnRequest r) {
    final p = r.pickup;
    final cancelled = r.status == RequestStatus.cancelled;
    final RequestStatusBadge badge;
    if (cancelled) {
      badge = const RequestStatusBadge(
        label: 'Cancelled',
        color: AppColors.discountRed,
        background: AppColors.lightPink,
      );
    } else if (p?.pickedUpAt != null) {
      badge = const RequestStatusBadge(label: 'Picked Up');
    } else if (p != null) {
      badge = const RequestStatusBadge(
        label: 'Scheduled',
        color: AppColors.infoBlue,
        background: AppColors.lightBlue,
      );
    } else {
      badge = const RequestStatusBadge(
        label: 'Awaiting Schedule',
        color: AppColors.secondaryText,
        background: AppColors.lightGrey,
      );
    }

    return DetailsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pickup Details',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              badge,
            ],
          ),
          const SizedBox(height: 10),
          if (p == null)
            Text(
              cancelled
                  ? 'No pickup was made for this request.'
                  : 'A pickup slot will be assigned soon. You will be '
                        'notified (simulated).',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryText,
              ),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.local_shipping_rounded, size: 24),
                const SizedBox(width: 14),
                Expanded(
                  child: _kv(
                    p.pickedUpAt != null ? 'Picked Up On' : 'Scheduled For',
                    DateFormatter.dateTime(p.pickedUpAt ?? p.scheduledFor),
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.only(left: 38),
              child: Divider(height: 22),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 38),
              child: Row(
                children: [
                  Expanded(child: _kv('Pickup Partner', p.partner)),
                  if (p.trackingId != null)
                    Expanded(child: _kv('Tracking ID', p.trackingId!)),
                ],
              ),
            ),
          ],
        ],
      ),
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

  Widget _whatsNext(ExchangeReturnRequest r) {
    final text = switch (r.status) {
      RequestStatus.submitted =>
        "We'll schedule a pickup and share the details with you.",
      RequestStatus.pickupScheduled =>
        'Keep the item ready in its original packaging with tags intact.',
      RequestStatus.pickedUp =>
        "Once the item reaches our warehouse, we'll inspect it.",
      RequestStatus.underReview =>
        r.isExchange
            ? "Once the inspection is complete, we'll confirm your exchange "
                  'and process the new item.'
            : "Once the inspection is complete, we'll process your refund "
                  'to the original payment method.',
      RequestStatus.exchangeCompleted =>
        'Nothing more to do — enjoy your new item!',
      RequestStatus.refunded =>
        'Nothing more to do. The refund shown is simulated in this demo.',
      RequestStatus.cancelled =>
        'You can raise a new request for eligible items within the '
            '${ReturnPolicy.windowDays}-day window.',
    };
    return DetailsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "What's Next?",
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.schedule_rounded, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
