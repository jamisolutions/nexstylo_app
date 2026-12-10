import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/exchange_return_model.dart';
import '../common/details_card.dart';
import 'request_status_badge.dart';

/// Simulated refund summary: amount, method and date, plus a clearly
/// labelled demo notice. No money is actually moved.
class RefundDetailsCard extends StatelessWidget {
  final RefundInfo refund;

  const RefundDetailsCard({super.key, required this.refund});

  @override
  Widget build(BuildContext context) {
    return DetailsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.currency_exchange_rounded,
                color: AppColors.infoBlue,
                size: 24,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Refund Details',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              const RequestStatusBadge(
                label: 'Refunded',
                icon: Icons.check_circle_rounded,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 34, top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _field(
                  'Refund Amount',
                  CurrencyFormatter.fromPaise(refund.amountP),
                  bold: true,
                ),
                _field('Refund Method', refund.method),
                _field(
                  'Refunded On',
                  '${DateFormatter.fullDate(refund.refundedAt)} · '
                      '${DateFormatter.time(refund.refundedAt)}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.successGreen,
                  size: 22,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Simulated refund (demo): in the live app the amount is '
                    'credited to your original payment method and may take '
                    '3–5 business days to reflect. No real money has been '
                    'transferred.',
                    style: TextStyle(fontSize: 12.5, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 15 : 14,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}
