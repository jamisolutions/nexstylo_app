import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Four-step progress indicator for the exchange / return workflow:
/// Select Item · Reason · Details · Review.
/// Completed steps are green, the active step is black, pending light grey.
class ExchangeReturnStepper extends StatelessWidget {
  final int currentStep; // 0-based
  static const labels = ['Select Item', 'Reason', 'Details', 'Review'];

  const ExchangeReturnStepper({super.key, required this.currentStep});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < labels.length; i++) Expanded(child: _step(i)),
      ],
    );
  }

  Widget _step(int i) {
    final completed = i < currentStep;
    final current = i == currentStep;
    final isFirst = i == 0;
    final isLast = i == labels.length - 1;

    final Widget node;
    if (completed) {
      node = Container(
        width: 30,
        height: 30,
        decoration: const BoxDecoration(
          color: AppColors.lightGreen,
          shape: BoxShape.circle,
        ),
        padding: const EdgeInsets.all(3),
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.successGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 15,
            color: AppColors.white,
          ),
        ),
      );
    } else {
      node = Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: current ? AppColors.primaryBlack : AppColors.lightGrey,
          shape: BoxShape.circle,
          border: current ? null : Border.all(color: AppColors.border),
        ),
        child: Text(
          '${i + 1}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: current ? AppColors.white : AppColors.secondaryText,
          ),
        ),
      );
    }

    final state = completed
        ? 'completed'
        : current
        ? 'current'
        : 'pending';
    return Semantics(
      label: 'Step ${i + 1} ${labels[i]}, $state',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: isFirst ? const SizedBox() : _line(i <= currentStep),
              ),
              node,
              Expanded(
                child: isLast ? const SizedBox() : _line(i < currentStep),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            labels[i],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: current ? FontWeight.w700 : FontWeight.w500,
              color: current || completed
                  ? AppColors.primaryText
                  : AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _line(bool active) => Container(
    height: 1.5,
    color: active ? AppColors.successGreen : AppColors.border,
  );
}
