import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/order_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/combo_provider.dart';
import '../../providers/coupon_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../core/network/api_exception.dart';
import '../../services/payment_api.dart';
import '../payment/phonepe_checkout_screen.dart';
import '../../providers/checkout_provider.dart';
import '../../providers/order_provider.dart';
import '../../services/payment_service.dart';
import '../../widgets/cart/price_details_card.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/information_banner.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/orders/order_item_card.dart';
import 'widgets/checkout_scaffold.dart';

/// Checkout Step 3 — Review Your Order (reference 5.png, panel 3).
class ReviewOrderScreen extends StatelessWidget {
  const ReviewOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutProvider>();
    final address = checkout.selectedAddress;
    final payment = checkout.selectedPaymentMethod;
    final breakdown = checkout.breakdown;
    final window = DateFormatter.estimate();
    final items = checkout.checkoutItems.map(OrderItem.fromCartItem).toList();

    final isCod = payment.isCod && !checkout.remote;
    final wallet = context.watch<WalletProvider>();
    final (_, coinP) = checkout.coinRedemption(
      wallet.settings,
      wallet.summary.available,
    );
    final payableP = breakdown.totalPayableP - coinP;
    final buttonLabel = isCod
        ? 'Place Order'
        : checkout.remote && payableP <= 0
        ? 'Place Order'
        : 'Place Order & Pay ${CurrencyFormatter.fromPaise(checkout.remote ? payableP : breakdown.totalPayableP)}';

    return CheckoutScaffold(
      step: 2,
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          const Text(
            'Review Your Order',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Please check your details before placing the order.',
            style: TextStyle(fontSize: 13.5, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 16),

          // Address summary
          CheckoutCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardHeader(
                  Icons.location_on_outlined,
                  'Delivery Address',
                  onEdit: () => Navigator.popUntil(
                    context,
                    ModalRoute.withName(AppRoutes.checkoutAddress),
                  ),
                ),
                const SizedBox(height: 8),
                if (address != null) ...[
                  Text(
                    address.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    address.formatted,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    address.phone,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Payment summary
          CheckoutCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardHeader(
                  Icons.credit_card_rounded,
                  'Payment Method',
                  onEdit: () => Navigator.popUntil(
                    context,
                    ModalRoute.withName(AppRoutes.checkoutPayment),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      checkout.remote
                          ? Icons.lock_outline_rounded
                          : payment.icon,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      checkout.remote ? 'PhonePe' : payment.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Items
          CheckoutCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cardHeader(
                  null,
                  'Order Items (${items.length})',
                  onEdit: () => Navigator.popUntil(
                    context,
                    ModalRoute.withName(AppRoutes.cart),
                  ),
                ),
                const SizedBox(height: 12),
                for (final c in checkout.comboLines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Combo: ${c.combo.name} × ${c.quantity}  (${c.picks.map((p) => p.size).join(', ')})',
                            style: const TextStyle(fontSize: 13.5),
                          ),
                        ),
                        Text(
                          CurrencyFormatter.fromPaise(c.linePriceP),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                for (var i = 0; i < items.length; i++) ...[
                  OrderItemCard(item: items[i]),
                  if (i != items.length - 1) const Divider(height: 24),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          InformationBanner(
            icon: Icons.local_shipping_outlined,
            tone: BannerTone.grey,
            title: 'Estimated Delivery',
            subtitle: window.range,
            trailing: Text(
              breakdown.freeShipping ? 'Free' : '',
              style: const TextStyle(
                color: AppColors.successGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 16),

          CheckoutCard(
            child: PriceDetailsCard(
              price: breakdown,
              couponCode: checkout.coupon?.code,
            ),
          ),
          if (checkout.remote && coinP > 0) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Nexcoins applied (estimate)'),
                Text(
                  '−${CurrencyFormatter.fromPaise(coinP)}',
                  style: const TextStyle(color: AppColors.successGreen),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),

          _PlaceOrderButton(label: buttonLabel),
          const SizedBox(height: 12),
          _TermsText(),
          const SizedBox(height: 8),
          if (!checkout.remote)
            const Center(
              child: Text(
                'Simulated checkout — no real transaction occurs.',
                style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cardHeader(IconData? icon, String title, {VoidCallback? onEdit}) {
    return Row(
      children: [
        if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
        Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const Spacer(),
        if (onEdit != null)
          GestureDetector(
            onTap: onEdit,
            behavior: HitTestBehavior.opaque,
            child: const Text(
              'Edit',
              style: TextStyle(
                decoration: TextDecoration.underline,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _PlaceOrderButton extends StatelessWidget {
  final String label;
  const _PlaceOrderButton({required this.label});

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutProvider>();

    return PrimaryButton(
      label: label,
      loading: checkout.isPlacing,
      trailingIcon: Icons.arrow_forward_rounded,
      onPressed: () => _placeOrder(context),
    );
  }

  Future<void> _placeOrder(BuildContext context) async {
    final checkout = context.read<CheckoutProvider>();
    final orders = context.read<OrderProvider>();
    final cart = context.read<CartProvider>();
    final navigator = Navigator.of(context);

    // Guard against duplicate submissions.
    if (!checkout.beginPlacing()) return;

    final address = checkout.selectedAddress;
    if (address == null) {
      checkout.endPlacing();
      return;
    }
    if (checkout.remote) {
      await _placeRemote(context, checkout, address.id);
      return;
    }

    // Phase 3: "Wallets" pays from the simulated Nexstylo Wallet balance.
    final wallet = context.read<WalletProvider>();
    final coupons = context.read<CouponProvider>();
    final payable = checkout.breakdown.totalPayableP;
    final payWithWallet = checkout.paymentMethodId == 'wallet';
    if (payWithWallet && !wallet.canPay(payable)) {
      checkout.endPlacing();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Insufficient Nexstylo Wallet balance '
              '(${CurrencyFormatter.fromPaise(wallet.balanceP)}). Add demo '
              'money or choose another method.',
            ),
          ),
        );
      return;
    }
    final couponCode = checkout.coupon?.code;
    final method = checkout.selectedPaymentMethod;

    // Online methods go through the (demo) payment gateway first. COD has
    // nothing to charge now.
    final payment = method.isCod
        ? const PaymentResult.success()
        : await PaymentService.charge(method: method, amountP: payable);

    final order = await orders.placeOrder(
      items: checkout.checkoutItems,
      address: address,
      paymentLabel: method.orderLabel,
      price: checkout.breakdown,
      paymentStatus: method.isCod
          ? PaymentStatus.pending
          : payment.success
          ? PaymentStatus.paid
          : PaymentStatus.failed,
      paymentFailureReason: payment.failureReason,
      couponCode: couponCode,
    );

    if (!payment.success) {
      // Keep the order (and its details) for a retry; nothing is charged,
      // no coins are earned and the coupon stays unused until it succeeds.
      cart.removeLines(checkout.checkoutLineIds);
      checkout.reset();
      navigator.pushNamedAndRemoveUntil(
        AppRoutes.paymentFailed,
        ModalRoute.withName(AppRoutes.shop),
        arguments: order.id,
      );
      return;
    }

    if (payWithWallet) await wallet.payForOrder(payable, order.id);
    await wallet.earnForOrder(payable);
    // A coupon is only marked used after the order succeeds.
    await coupons.markUsed(couponCode);

    // Remove purchased items from the cart.
    cart.removeLines(checkout.checkoutLineIds);
    checkout.reset();

    // Clear the checkout stack so returning never re-places the order.
    navigator.pushNamedAndRemoveUntil(
      AppRoutes.orderSuccess,
      ModalRoute.withName(AppRoutes.shop),
      arguments: order,
    );
  }
}

/// Real checkout: `make-payment` -> PhonePe WebView -> `check-payment`.
Future<void> _placeRemote(
  BuildContext context,
  CheckoutProvider checkout,
  String addressId,
) async {
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final cart = context.read<CartProvider>();
  final orders = context.read<OrderProvider>();
  final wallet = context.read<WalletProvider>();
  final comboProvider = Provider.of<ComboProvider?>(context, listen: false);
  void say(String m) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));

  PaymentStart start;
  try {
    start = await PaymentApi.start(
      items: checkout.checkoutItems,
      addressId: addressId,
      couponCode: checkout.coupon?.code,
      useCoins: checkout.useCoins,
      combos: [
        for (final c in checkout.comboLines)
          {
            'comboId': c.combo.id,
            'quantity': c.quantity,
            'sizes': [for (final p in c.picks) p.toApi()],
          },
      ],
    );
  } on ApiException catch (e) {
    checkout.endPlacing();
    say(e.message);
    return;
  }

  String? txn = start.transactionId;
  if (!start.freeOrder) {
    final returned = await navigator.push<String?>(
      MaterialPageRoute(
        builder: (_) => PhonePeCheckoutScreen(redirectUrl: start.redirectUrl!),
      ),
    );
    txn = returned ?? txn;
    if (returned == null) {
      // Left the payment page without finishing.
      checkout.endPlacing();
      say('Payment not completed. You can try again.');
      return;
    }
    final outcome = await PaymentApi.settle(txn!);
    if (outcome.state == PaymentState.failed) {
      checkout.endPlacing();
      unawaited(wallet.loadFromServer());
      say('Payment failed. You have not been charged.');
      return;
    }
    if (outcome.state == PaymentState.pending) {
      checkout.endPlacing();
      checkout.reset();
      unawaited(cart.loadFromServer());
      unawaited(orders.loadFromServer());
      say('Your payment is still being confirmed. Check My Orders shortly.');
      navigator.pushNamedAndRemoveUntil(
        AppRoutes.orders,
        ModalRoute.withName(AppRoutes.shop),
      );
      return;
    }
  }

  // Paid (or free): the server already cleared the bought items.
  await Future.wait([
    cart.loadFromServer(),
    comboProvider?.loadCart() ?? Future<void>.value(),
    orders.loadFromServer(),
    wallet.loadFromServer(),
  ]);
  checkout.reset();
  final placed = txn == null
      ? (orders.orders.isEmpty ? null : orders.orders.first)
      : orders.orders.where((o) => o.merchantTxnId == txn).firstOrNull ??
            (orders.orders.isEmpty ? null : orders.orders.first);
  if (placed == null) {
    navigator.pushNamedAndRemoveUntil(
      AppRoutes.orders,
      ModalRoute.withName(AppRoutes.shop),
    );
    return;
  }
  navigator.pushNamedAndRemoveUntil(
    AppRoutes.orderSuccess,
    ModalRoute.withName(AppRoutes.shop),
    arguments: placed,
  );
}

class _TermsText extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'By placing this order, you agree to our ',
          style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
        ),
        _link(
          context,
          'Terms & Conditions',
          'These are demo Terms & Conditions for the NEXSTYLO prototype. '
              'No real purchase, contract or payment is created.',
        ),
        const Text(
          ' and ',
          style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
        ),
        _link(
          context,
          'Privacy Policy',
          'This is a demo Privacy Policy. No personal or payment data is '
              'collected or stored beyond local mock order history.',
        ),
        const Text(
          '.',
          style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
        ),
      ],
    );
  }

  Widget _link(BuildContext context, String label, String body) {
    return GestureDetector(
      onTap: () => AppDialogs.info(context, title: label, body: body),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.primaryText,
          fontWeight: FontWeight.w600,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }
}
