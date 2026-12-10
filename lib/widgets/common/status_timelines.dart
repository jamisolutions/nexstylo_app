import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

enum TimelineState { done, current, pending }

/// One entry of a vertical / horizontal status timeline.
class TimelineEntry {
  final String title;
  final String? subtitle;
  final String? description;
  final IconData? icon;
  final TimelineState state;

  const TimelineEntry({
    required this.title,
    required this.state,
    this.subtitle,
    this.description,
    this.icon,
  });
}

/// Vertical timeline: green check circles for completed stages, a highlighted
/// green ring for the current stage and grey outlined circles for pending
/// stages, joined by vertical connector lines.
class VerticalStatusTimeline extends StatelessWidget {
  final List<TimelineEntry> entries;
  final double gap;

  const VerticalStatusTimeline({
    super.key,
    required this.entries,
    this.gap = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < entries.length; i++)
          _row(
            entries[i],
            i == entries.length - 1,
            i + 1 < entries.length
                ? entries[i + 1].state != TimelineState.pending
                : false,
          ),
      ],
    );
  }

  Widget _row(TimelineEntry e, bool isLast, bool nextReached) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                _node(e),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: nextReached
                          ? AppColors.successGreen
                          : AppColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 2, bottom: isLast ? 0 : gap),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryText,
                    ),
                  ),
                  if (e.subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      e.subtitle!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                  if (e.description != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      e.description!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _node(TimelineEntry e) {
    switch (e.state) {
      case TimelineState.done:
        return Container(
          width: 26,
          height: 26,
          decoration: const BoxDecoration(
            color: AppColors.successGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 16,
            color: AppColors.white,
          ),
        );
      case TimelineState.current:
        return Container(
          width: 34,
          height: 34,
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(
            color: AppColors.lightGreen,
            shape: BoxShape.circle,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.successGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(
              e.icon ?? Icons.check_rounded,
              size: 15,
              color: AppColors.white,
            ),
          ),
        );
      case TimelineState.pending:
        return Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: AppColors.lightGrey,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.secondaryText, width: 1.5),
          ),
        );
    }
  }
}

/// Horizontal timeline (Requested · Pickup · Under Review · Completed).
/// Completed stages are green, the active stage is larger, pending grey.
class HorizontalStatusTimeline extends StatelessWidget {
  final List<TimelineEntry> entries;
  final bool cancelled;

  const HorizontalStatusTimeline({
    super.key,
    required this.entries,
    this.cancelled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < entries.length; i++) Expanded(child: _stage(i)),
      ],
    );
  }

  Widget _stage(int i) {
    final e = entries[i];
    final reached = e.state != TimelineState.pending;
    final isFirst = i == 0;
    final isLast = i == entries.length - 1;
    final nextReached =
        !isLast && entries[i + 1].state != TimelineState.pending;
    return Column(
      children: [
        SizedBox(
          height: 38,
          child: Row(
            children: [
              Expanded(child: isFirst ? const SizedBox() : _line(reached)),
              _node(e),
              Expanded(child: isLast ? const SizedBox() : _line(nextReached)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          e.title,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: TextStyle(
            fontSize: 12,
            fontWeight: e.state == TimelineState.current
                ? FontWeight.w700
                : FontWeight.w500,
            color: reached ? AppColors.primaryText : AppColors.secondaryText,
          ),
        ),
        if (e.subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            e.subtitle!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ],
    );
  }

  Widget _line(bool active) => Container(
    height: 2,
    color: active ? AppColors.successGreen : AppColors.border,
  );

  Widget _node(TimelineEntry e) {
    final red = cancelled && e.state == TimelineState.current;
    switch (e.state) {
      case TimelineState.done:
        return Container(
          width: 26,
          height: 26,
          decoration: const BoxDecoration(
            color: AppColors.successGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 16,
            color: AppColors.white,
          ),
        );
      case TimelineState.current:
        return Container(
          width: 38,
          height: 38,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: red ? AppColors.lightPink : AppColors.lightGreen,
            shape: BoxShape.circle,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: red ? AppColors.discountRed : AppColors.successGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(
              e.icon ?? Icons.check_rounded,
              size: 16,
              color: AppColors.white,
            ),
          ),
        );
      case TimelineState.pending:
        return Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: AppColors.border,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFD1D5DB), width: 1.5),
          ),
        );
    }
  }
}
