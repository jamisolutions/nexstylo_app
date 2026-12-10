import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/nexcoin_models.dart';
import '../../providers/checkout_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../widgets/cart/coupon_input.dart';
import '../../widgets/checkout/payment_method_card.dart';
import '../../widgets/common/information_banner.dart';
import '../../widgets/common/primary_button.dart';
import '../payment/payment_failed_screen.dart';
import 'widgets/checkout_scaffold.dart';

/// Checkout Step 2 — Select Payment Method (reference 5.png, panel 2).
class PaymentScreen extends StatelessWidget {
  const PaymentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutProvider>();

    return CheckoutScaffold(
      step: 1,
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          const Text(
            'Select Payment Method',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Choose your preferred payment method',
            style: TextStyle(fontSize: 13.5, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 16),
          if (checkout.remote) ...[
            const _PhonePeCard(),
            const SizedBox(height: 12),
            const _NexcoinToggle(),
          ] else
            ...kPaymentMethods.map(
              (m) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PaymentMethodCard(
                  method: m,
                  selected: checkout.paymentMethodId == m.id,
                  onSelect: () => checkout.selectPayment(m.id),
                  expandedChild: m.id == 'upi'
                      ? const _UpiExpanded()
                      : m.id == 'wallet'
                      ? const _WalletBalanceNote()
                      : null,
                ),
              ),
            ),
          const SizedBox(height: 6),
          const InformationBanner(
            icon: Icons.shield_outlined,
            title: '100% Secure Payments',
            subtitle: 'Your payment information is encrypted and secure.',
          ),
          const SizedBox(height: 10),
          if (!checkout.remote)
            const Text(
              'This is a frontend prototype — no real payment is processed.',
              style: TextStyle(fontSize: 11.5, color: AppColors.secondaryText),
            ),
          if (!checkout.remote && !checkout.selectedPaymentMethod.isCod) ...[
            const SizedBox(height: 10),
            const DemoFailureSwitch(
              label: 'Demo: simulate a failed payment for this order',
            ),
          ],
          const SizedBox(height: 20),
          if (checkout.remote)
            if (checkout.coupon != null)
              InformationBanner(
                icon: Icons.local_offer_outlined,
                title: 'Coupon ${checkout.coupon!.code} applied',
                subtitle:
                    'You save ${CurrencyFormatter.fromPaise(checkout.breakdown.couponDiscountP)}. '
                    'Change coupons from your bag.',
              )
            else
              const Text(
                'Have a coupon? Apply it from your bag before checkout.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.secondaryText,
                ),
              )
          else
            Row(
              children: const [
                Icon(Icons.local_offer_outlined, size: 20),
                SizedBox(width: 8),
                Text(
                  'Apply Coupon / Promo Code',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          if (!checkout.remote) const SizedBox(height: 12),
          if (!checkout.remote)
            CouponInput(
              appliedCoupon: checkout.coupon,
              couponDiscountP: checkout.breakdown.couponDiscountP,
              onApply: checkout.applyCoupon,
              onRemove: checkout.removeCoupon,
            ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text('Back'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: PrimaryButton(
                  label: 'Continue to Review',
                  trailingIcon: Icons.arrow_forward_rounded,
                  onPressed: () {
                    checkout.goToStep(2);
                    Navigator.pushNamed(context, AppRoutes.checkoutReview);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UpiExpanded extends StatelessWidget {
  const _UpiExpanded();

  static const _apps = [
    [Icons.account_balance_wallet_rounded, 'Google Pay'],
    [Icons.phone_android_rounded, 'PhonePe'],
    [Icons.account_balance_rounded, 'Paytm'],
    [Icons.more_horiz_rounded, 'More'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pay instantly with any UPI app',
          style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
        ),
        const SizedBox(height: 12),
        Row(
          children: _apps.map((a) {
            return Expanded(
              child: Column(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: AppColors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(a[0] as IconData, size: 22),
                  ),
                  const SizedBox(height: 6),
                  Text(a[1] as String, style: const TextStyle(fontSize: 11)),
                ],
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: const [
              Icon(Icons.account_balance_wallet_outlined, size: 20),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enter UPI ID',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'example@upi',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: AppColors.secondaryText),
            ],
          ),
        ),
      ],
    );
  }
}

/// Phase 3: the Wallets option pays from the simulated Nexstylo Wallet.
class _WalletBalanceNote extends StatelessWidget {
  const _WalletBalanceNote();

  @override
  Widget build(BuildContext context) {
    final balance = context.watch<WalletProvider>().balanceP;
    final payable = context.watch<CheckoutProvider>().breakdown.totalPayableP;
    final enough = balance >= payable;
    return Text(
      'Nexstylo Wallet balance: ${CurrencyFormatter.fromPaise(balance)} '
      '(demo money)${enough ? '' : ' — not enough for this order'}',
      style: TextStyle(
        fontSize: 12.5,
        color: enough ? AppColors.secondaryText : AppColors.discountRed,
      ),
    );
  }
}

/// Remote checkout: PhonePe is the only payment option (no COD).
class _PhonePeCard extends StatelessWidget {
  const _PhonePeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lightPink,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppColors.primaryText),
      ),
      child: Row(
        children: const [
          Icon(Icons.lock_outline_rounded, size: 24),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pay with PhonePe',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 2),
                Text(
                  'UPI, cards, net banking and wallets on the secure PhonePe page',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Spend Nexcoins at checkout (`make-payment {useCoins:true}`).
class _NexcoinToggle extends StatelessWidget {
  const _NexcoinToggle();

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutProvider>();
    final wallet = context.watch<WalletProvider>();
    final balance = wallet.summary.available;
    if (!wallet.settings.redeemEnabled || balance <= 0) {
      return const SizedBox.shrink();
    }
    final (coins, discountP) = checkout.coinRedemption(
      wallet.settings,
      balance,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.stars_rounded, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Use Nexcoins (${formatCoins(balance)} available)',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  checkout.useCoins
                      ? 'About ${formatCoins(coins)} coins · −${CurrencyFormatter.fromPaise(discountP)} (final amount set at payment)'
                      : '1 coin = ₹${formatCoins(wallet.settings.redeemCoinValue)} off',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          Switch(value: checkout.useCoins, onChanged: checkout.setUseCoins),
        ],
      ),
    );
  }
}
