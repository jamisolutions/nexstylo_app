import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/exchange_return_model.dart';
import '../../models/request_status_model.dart';

/// Colour + icon for a request status tone: green completed, blue
/// processing, red cancelled, grey pending.
class RequestStatusVisual {
  final Color color;
  final Color background;
  final IconData icon;

  const RequestStatusVisual(this.color, this.background, this.icon);

  factory RequestStatusVisual.of(RequestStatus status) {
    switch (status.tone) {
      case RequestTone.completed:
        return const RequestStatusVisual(
          AppColors.successGreen,
          AppColors.lightGreen,
          Icons.check_circle_rounded,
        );
      case RequestTone.processing:
        return const RequestStatusVisual(
          AppColors.infoBlue,
          AppColors.lightBlue,
          Icons.schedule_rounded,
        );
      case RequestTone.cancelled:
        return const RequestStatusVisual(
          AppColors.discountRed,
          AppColors.lightPink,
          Icons.cancel_rounded,
        );
      case RequestTone.pending:
        return const RequestStatusVisual(
          AppColors.secondaryText,
          AppColors.lightGrey,
          Icons.hourglass_empty_rounded,
        );
    }
  }
}

/// "Completed on 29 Sep, 2024"-style line for the current status.
String requestStatusDateLine(ExchangeReturnRequest r) {
  final d = DateFormatter.fullDate(r.statusDate);
  switch (r.status) {
    case RequestStatus.submitted:
      return 'Requested on $d';
    case RequestStatus.pickupScheduled:
      return r.pickup == null
          ? 'Pickup scheduled on $d'
          : 'Pickup on ${DateFormatter.fullDate(r.pickup!.scheduledFor)}';
    case RequestStatus.pickedUp:
      return 'Picked up on $d';
    case RequestStatus.underReview:
      return 'Under review since $d';
    case RequestStatus.exchangeCompleted:
      return 'Completed on $d';
    case RequestStatus.refunded:
      return 'Refunded on $d';
    case RequestStatus.cancelled:
      return 'Cancelled on $d';
  }
}

/// Small rounded status pill, e.g. "Picked Up", "Delivered", "Refunded".
class RequestStatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;
  final IconData? icon;

  const RequestStatusBadge({
    super.key,
    required this.label,
    this.color = AppColors.successGreen,
    this.background = AppColors.lightGreen,
    this.icon,
  });

  factory RequestStatusBadge.status(RequestStatus status) {
    final v = RequestStatusVisual.of(status);
    return RequestStatusBadge(
      label: status.label,
      color: v.color,
      background: v.background,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
