import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_nav.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/checkout_model.dart';
import '../../models/order_model.dart';
import '../../providers/checkout_provider.dart';
import '../../providers/coupon_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../services/payment_service.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/orders/order_flow_widgets.dart';

/// Payment Failed (reference 24.png). The order is kept (payment status
/// "failed") so retries never lose its details; it is only marked paid when
/// a (demo) payment attempt actually succeeds.
class PaymentFailedScreen extends StatelessWidget {
  final String orderId;
  const PaymentFailedScreen({super.key, required this.orderId});

  /// Online methods offered for a retry (COD is not a payment retry).
  static List<PaymentMethod> get retryMethods =>
      kPaymentMethods.where((m) => !m.isCod).toList();

  static PaymentMethod methodFor(Order order) => retryMethods.firstWhere(
    (m) => m.orderLabel == order.paymentLabel,
    orElse: () => retryMethods.first,
  );

  Future<void> _pay(BuildContext context, Order order, PaymentMethod m) async {
    final orders = context.read<OrderProvider>();
    final wallet = Provider.of<WalletProvider?>(context, listen: false);
    final coupons = Provider.of<CouponProvider?>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final amount = order.price.totalPayableP;

    final result = await orders.retryPayment(
      order.id,
      method: m,
      beforeCharge: (o) async {
        if (m.id == 'wallet' && wallet != null && !wallet.canPay(amount)) {
          return 'Insufficient Nexstylo Wallet balance '
              '(${CurrencyFormatter.fromPaise(wallet.balanceP)}). Add demo '
              'money or choose another method.';
        }
        return null;
      },
    );
    if (!result.success) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Payment failed again. No amount was charged.'),
          ),
        );
      return;
    }
    if (m.id == 'wallet') await wallet?.payForOrder(amount, order.id);
    await wallet?.earnForOrder(amount);
    await coupons?.markUsed(order.couponCode);
    final paid = orders.byId(order.id)!;
    navigator.pushNamedAndRemoveUntil(
      AppRoutes.orderSuccess,
      ModalRoute.withName(AppRoutes.shop),
      arguments: paid,
    );
  }

  Future<void> _chooseMethod(BuildContext context, Order order) async {
    final current = methodFor(order);
    final picked = await showModalBottomSheet<PaymentMethod>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose a Payment Method',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Pay ${CurrencyFormatter.fromPaise(order.price.totalPayableP)} '
                'for order #${order.id}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.secondaryText,
                ),
              ),
              const SizedBox(height: 12),
              for (final m in retryMethods)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(m.icon),
                  title: Text(
                    m.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    m.id == current.id
                        ? '${m.subtitle} · used last time'
                        : m.subtitle,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.pop(sheet, m),
                ),
              const SizedBox(height: 4),
              const Text(
                'Demo payment — no card number, PIN, password or OTP is '
                'collected.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && context.mounted) {
      await _pay(context, order, picked);
    }
  }

  void _bankHelp(BuildContext context) {
    const tips = [
      (
        Icons.account_balance_wallet_outlined,
        'Check your balance',
        'Make sure your account or card has enough funds for this payment.',
      ),
      (
        Icons.block_outlined,
        'Daily limits & restrictions',
        'Your bank may block online, international or high-value payments, '
            'or you may have hit a daily UPI / card limit.',
      ),
      (
        Icons.wifi_off_rounded,
        'Network or timeout',
        'A weak connection or an unanswered UPI request can time out. Try '
            'again on a stable network.',
      ),
      (
        Icons.receipt_long_outlined,
        'Money debited?',
        'If an amount was debited for a failed payment, banks normally '
            'reverse it automatically within 5–7 business days.',
      ),
    ];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Check with Your Bank',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              for (final (icon, title, body) in tips)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(icon),
                  title: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(body),
                ),
              const SizedBox(height: 8),
              PrimaryButton(
                label: 'Got it',
                onPressed: () => Navigator.pop(sheet),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderProvider>();
    final order = orders.byId(orderId);
    if (order == null) {
      return const NexstyloPageScaffold(
        header: HeaderIcons.searchBag,
        children: [
          SizedBox(height: 80),
          EmptyStateWidget(
            icon: Icons.receipt_long_outlined,
            title: 'Order not found',
            message: 'We could not find this order.',
          ),
        ],
      );
    }
    if (!order.paymentFailed || order.status == OrderStatus.cancelled) {
      return NexstyloPageScaffold(
        header: HeaderIcons.searchBag,
        children: [
          const SizedBox(height: 60),
          EmptyStateWidget(
            icon: order.isPaid
                ? Icons.check_circle_outline_rounded
                : Icons.info_outline_rounded,
            title: order.status == OrderStatus.cancelled
                ? 'Order cancelled'
                : order.isPaid
                ? 'Payment completed'
                : 'No payment due',
            message: 'There is no failed payment to retry for this order.',
            actionLabel: 'View Order',
            onAction: () => Navigator.pushReplacementNamed(
              context,
              AppRoutes.orderDetails,
              arguments: order.id,
            ),
          ),
        ],
      );
    }
    final paying = orders.isPaying(order.id);
    final method = methodFor(order);

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBag,
      children: [
        const StatusHero(success: false),
        const StatusTitle(
          title: 'Payment Failed',
          message:
              "We couldn't process your payment. Please try again or use a "
              'different payment method.',
        ),
        const SizedBox(height: 18),
        ToneCard.pink(
          icon: Icons.error_outline_rounded,
          title: 'Reason for failure',
          body: order.paymentFailureReason ?? PaymentService.bankDeclined,
        ),
        const SizedBox(height: 12),
        OrderLineSummary(
          item: order.items.first,
          showMrp: false,
          trailing: SummaryMeta([
            ('Order ID', false),
            ('#${order.id}', true),
            (
              DateFormatter.dateTime(order.paymentAttemptAt ?? order.placedAt),
              false,
            ),
          ]),
        ),
        if (order.items.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '+ ${order.items.length - 1} more item'
              '${order.items.length == 2 ? '' : 's'} · Total '
              '${CurrencyFormatter.fromPaise(order.price.totalPayableP)}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.secondaryText,
              ),
            ),
          ),
        const SizedBox(height: 20),
        const FlowSectionTitle('What would you like to do?'),
        ActionRow(
          dark: true,
          loading: paying,
          icon: Icons.refresh_rounded,
          title: paying ? 'Processing payment…' : 'Try Again',
          subtitle: 'Use the same payment method (${method.title})',
          onTap: paying ? null : () => _pay(context, order, method),
        ),
        ActionRow(
          icon: Icons.credit_card_outlined,
          title: 'Choose a Different Payment Method',
          subtitle: 'Use UPI, Card, Net Banking or Wallet',
          onTap: paying ? null : () => _chooseMethod(context, order),
        ),
        ActionRow(
          icon: Icons.verified_user_outlined,
          title: 'Check with Your Bank',
          subtitle: 'Ensure sufficient balance or remove any restrictions',
          onTap: () => _bankHelp(context),
        ),
        ActionRow(
          icon: Icons.help_outline_rounded,
          title: 'Need Help?',
          subtitle: 'Contact our support team for assistance',
          onTap: () => Navigator.pushNamed(context, AppRoutes.contactUs),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 50,
          child: OutlinedButton(
            onPressed: paying
                ? null
                : () => AppNav.openTab(context, AppRoutes.orders),
            child: const Text('Back to Orders'),
          ),
        ),
        const SizedBox(height: 14),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 16,
              color: AppColors.secondaryText,
            ),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                'Your payment information is secure and encrypted.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.secondaryText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const DemoFailureSwitch(
          label: 'Demo: make the next payment attempt fail',
        ),
      ],
    );
  }
}

/// Clearly labelled demo control for [PaymentService.failNextPayment].
class DemoFailureSwitch extends StatelessWidget {
  final String label;
  const DemoFailureSwitch({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PaymentService.failNextPayment,
      builder: (context, fail, _) => Container(
        decoration: BoxDecoration(
          color: AppColors.lightGrey.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(10),
        ),
        child: SwitchListTile.adaptive(
          value: fail,
          onChanged: (v) => PaymentService.failNextPayment.value = v,
          dense: true,
          title: Text(label, style: const TextStyle(fontSize: 13)),
          subtitle: const Text(
            'Simulated payments — no real gateway is connected and no money '
            'moves.',
            style: TextStyle(fontSize: 11.5),
          ),
        ),
      ),
    );
  }
}
