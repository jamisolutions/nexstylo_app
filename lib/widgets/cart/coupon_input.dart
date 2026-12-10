import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/coupon_model.dart';
import '../../providers/cart_provider.dart';

/// Reusable coupon entry + applied/invalid feedback. Driven by callbacks so it
/// works for both the cart and the checkout payment step (shared coupon state).
class CouponInput extends StatefulWidget {
  final Coupon? appliedCoupon;
  final int couponDiscountP;
  final FutureOr<CouponResult> Function(String code) onApply;
  final VoidCallback onRemove;

  const CouponInput({
    super.key,
    required this.appliedCoupon,
    required this.couponDiscountP,
    required this.onApply,
    required this.onRemove,
  });

  @override
  State<CouponInput> createState() => _CouponInputState();
}

class _CouponInputState extends State<CouponInput> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    FocusScope.of(context).unfocus();
    final code = _controller.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Enter a coupon code');
      return;
    }
    final result = await widget.onApply(code);
    if (!mounted) return;
    setState(() => _error = result.success ? null : result.message);
    if (result.success) _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.appliedCoupon != null) {
      return _applied(widget.appliedCoupon!);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: 'Enter coupon code',
                ),
                onSubmitted: (_) => _apply(),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: AppSizes.buttonHeight - 6,
              child: ElevatedButton(
                onPressed: _apply,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(90, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                ),
                child: const Text('Apply'),
              ),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 16,
                color: AppColors.discountRed,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.discountRed,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _applied(Coupon coupon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 20,
                color: AppColors.successGreen,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Coupon Applied!',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.successGreen,
                      ),
                    ),
                    Text(
                      coupon.code,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '- ${CurrencyFormatter.fromPaise(widget.couponDiscountP)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.successGreen,
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: widget.onRemove,
                behavior: HitTestBehavior.opaque,
                child: const Text(
                  'Remove',
                  style: TextStyle(
                    decoration: TextDecoration.underline,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
            ],
          ),
          if (widget.couponDiscountP > 0) ...[
            const SizedBox(height: 6),
            Text(
              'You are saving '
              '${CurrencyFormatter.fromPaise(widget.couponDiscountP)} on this order.',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.secondaryText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
