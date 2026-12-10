import 'package:flutter/material.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/exchange_return_model.dart';
import '../../models/request_status_model.dart';
import '../common/status_timelines.dart';

/// Five-stage vertical progress for a request (success screen). Only stages
/// recorded in the request's status times are complete.
List<TimelineEntry> requestVerticalEntries(ExchangeReturnRequest r) {
  final finalStatus = r.isExchange
      ? RequestStatus.exchangeCompleted
      : RequestStatus.refunded;
  final stages = <(RequestStatus, String, String)>[
    (
      RequestStatus.submitted,
      'Request Submitted',
      'Your request has been submitted successfully.',
    ),
    (
      RequestStatus.pickupScheduled,
      'Pickup Scheduled',
      "We'll notify you once the pickup is scheduled.",
    ),
    (
      RequestStatus.pickedUp,
      'Item Picked Up',
      'Our team will pick up the item from your address.',
    ),
    (
      RequestStatus.underReview,
      'Processing',
      "We'll inspect the item and process your "
          '${r.isExchange ? 'exchange' : 'refund'}.',
    ),
    (
      finalStatus,
      r.isExchange ? 'Exchange Confirmed' : 'Return Completed',
      r.isExchange
          ? "You'll receive an update once the exchange is completed."
          : "You'll receive an update once the refund is processed.",
    ),
  ];
  return [
    for (final s in stages)
      TimelineEntry(
        title: s.$2,
        state: r.statusTimes.containsKey(s.$1)
            ? TimelineState.done
            : TimelineState.pending,
        subtitle: r.statusTimes[s.$1] == null
            ? null
            : DateFormatter.dateTime(r.statusTimes[s.$1]!),
        description: s.$3,
      ),
  ];
}

/// Four-stage horizontal progress (Requested · Pickup · Under Review ·
/// Completed) for the status screen.
List<TimelineEntry> requestHorizontalEntries(ExchangeReturnRequest r) {
  String? date(RequestStatus s) {
    final d = r.statusTimes[s];
    return d == null ? null : DateFormatter.shortDate(d);
  }

  if (r.status == RequestStatus.cancelled) {
    return [
      TimelineEntry(
        title: 'Requested',
        state: TimelineState.done,
        subtitle: date(RequestStatus.submitted),
      ),
      TimelineEntry(
        title: 'Cancelled',
        state: TimelineState.current,
        subtitle: date(RequestStatus.cancelled),
        icon: Icons.close_rounded,
      ),
      const TimelineEntry(title: 'Under Review', state: TimelineState.pending),
      const TimelineEntry(title: 'Completed', state: TimelineState.pending),
    ];
  }

  final idx = r.status.stageIndex;
  final done = r.status.isFinal;
  TimelineState stateFor(int i) {
    if (i < idx || (done && i == idx)) return TimelineState.done;
    if (i == idx) return TimelineState.current;
    return TimelineState.pending;
  }

  return [
    TimelineEntry(
      title: 'Requested',
      state: stateFor(0),
      subtitle: date(RequestStatus.submitted),
      icon: Icons.receipt_long_outlined,
    ),
    TimelineEntry(
      title: 'Pickup',
      state: stateFor(1),
      subtitle:
          date(RequestStatus.pickedUp) ?? date(RequestStatus.pickupScheduled),
      icon: Icons.local_shipping_outlined,
    ),
    TimelineEntry(
      title: 'Under Review',
      state: stateFor(2),
      subtitle: date(RequestStatus.underReview),
      icon: Icons.fact_check_outlined,
    ),
    TimelineEntry(
      title: 'Completed',
      state: stateFor(3),
      subtitle: date(
        r.isExchange ? RequestStatus.exchangeCompleted : RequestStatus.refunded,
      ),
      icon: Icons.check_rounded,
    ),
  ];
}
