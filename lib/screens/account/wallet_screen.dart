import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/wallet_transaction_model.dart';
import '../../providers/wallet_provider.dart';
import '../../widgets/account/account_dialogs.dart';
import 'nexcoin_wallet_view.dart';
import '../../widgets/account/profile_widgets.dart';
import '../../widgets/account/wallet_widgets.dart';
import '../../widgets/common/demo_note.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';

/// Phase 3 · Screen 2 — Nexstylo Wallet (11.png, top row, panel 2).
/// All balances and transactions are simulated demo money.
class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final wallet = context.watch<WalletProvider>();
    if (wallet.remote) return const NexcoinWalletView();
    final bonusRule =
        'On adding ${CurrencyFormatter.fromPaise(WalletRules.bonusThresholdP)}'
        ' or more';

    return NexstyloPageScaffold(
      header: HeaderIcons.settings,
      tab: NavTab.profile,
      onSettings: () => AccountDialogs.settings(context),
      children: [
        WalletBalanceCard(balanceP: wallet.balanceP),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: PrimaryButton(
                label: 'Add Money',
                onPressed: () => _addMoney(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _history(context),
                child: const Text('View History'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        RewardOfferBanner(
          title: 'Get ${WalletRules.bonusPercent}% extra',
          subtitle: bonusRule,
          onTap: () => _addMoney(context),
        ),
        const SizedBox(height: 10),
        _menuRow(
          icon: Icons.receipt_long_outlined,
          iconColor: AppColors.primaryText,
          title: 'Wallet Transactions',
          onTap: () => _history(context),
        ),
        _menuRow(
          icon: Icons.monetization_on_rounded,
          iconColor: AppColors.membershipGold,
          title: 'Redeem Coins',
          value: MembershipCard.formatPoints(wallet.rewardPoints),
          onTap: () => _redeem(context),
        ),
        _menuRow(
          icon: Icons.local_offer_rounded,
          iconColor: AppColors.discountRed,
          title: 'Offers for You',
          onTap: () => Navigator.pushNamed(context, AppRoutes.myCoupons),
        ),
        const SizedBox(height: 14),
        const _HowToUse(),
        const SizedBox(height: 12),
        const DemoNote(
          'Demo wallet: balances, coins and transactions are simulated on '
          'this device and have no monetary value. No payment app or bank is '
          'contacted.',
        ),
      ],
    );
  }

  Widget _menuRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
    String? value,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: iconColor),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (value != null)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.secondaryText,
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _addMoney(BuildContext context) async {
    final result = await showModalBottomSheet<WalletResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _AddMoneySheet(),
    );
    if (result != null && context.mounted) _snack(context, result.message);
  }

  static Future<void> _redeem(BuildContext context) async {
    final wallet = context.read<WalletProvider>();
    final coins = wallet.redeemableCoins;
    if (coins < WalletRules.coinBlock) {
      _snack(context, 'You need at least 100 coins to redeem');
      return;
    }
    final valueP = coins * WalletRules.paisePerCoin;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Redeem Coins'),
        content: Text(
          'Redeem ${MembershipCard.formatPoints(coins)} coins for '
          '${CurrencyFormatter.fromPaise(valueP)} of demo wallet balance?\n\n'
          '100 coins = ₹10. Simulated — coins have no cash value.',
          style: const TextStyle(color: AppColors.secondaryText, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.secondaryText),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Redeem',
              style: TextStyle(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final result = await wallet.redeemCoins(coins);
    if (context.mounted) _snack(context, result.message);
  }

  static void _history(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (context, controller) {
          final txns = context.watch<WalletProvider>().transactions;
          return ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(
              AppSizes.lg,
              16,
              AppSizes.lg,
              AppSizes.lg,
            ),
            children: [
              const Text(
                'Wallet Transactions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const DemoNote('Simulated history stored on this device.'),
              const SizedBox(height: 8),
              if (txns.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'No transactions yet.',
                    style: TextStyle(color: AppColors.secondaryText),
                  ),
                ),
              for (final t in txns) WalletTransactionTile(txn: t),
            ],
          );
        },
      ),
    );
  }

  static void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _HowToUse extends StatelessWidget {
  const _HowToUse();

  @override
  Widget build(BuildContext context) {
    Widget row(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: AppColors.lightGreen,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, size: 15, color: AppColors.successGreen),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryText,
              ),
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How to Use',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
          ),
          row(Icons.shopping_bag_outlined, 'Use wallet balance at checkout'),
          row(
            Icons.verified_user_outlined,
            'Pay with "Wallets" on the payment step',
          ),
          row(Icons.redeem_outlined, 'Earn rewards on every purchase'),
        ],
      ),
    );
  }
}

/// Simulated amount picker. Validates the amount and prevents double taps.
class _AddMoneySheet extends StatefulWidget {
  const _AddMoneySheet();

  @override
  State<_AddMoneySheet> createState() => _AddMoneySheetState();
}

class _AddMoneySheetState extends State<_AddMoneySheet> {
  final _amount = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  int get _amountP => (int.tryParse(_amount.text) ?? 0) * 100;

  Future<void> _submit() async {
    final wallet = context.read<WalletProvider>();
    final error = wallet.validateAddAmount(_amountP);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final result = await wallet.addMoney(_amountP);
    if (!mounted) return;
    if (result.success) {
      Navigator.pop(context, result);
    } else {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<WalletProvider>().isBusy;
    final bonus = WalletRules.bonusFor(_amountP);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.lg,
            16,
            AppSizes.lg,
            AppSizes.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Money',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const DemoNote(
                'Simulated top-up — no payment app is opened and no money is '
                'charged.',
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _amount,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                onChanged: (_) => setState(() => _error = null),
                decoration: InputDecoration(
                  prefixText: '₹ ',
                  hintText: 'Enter amount',
                  errorText: _error,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final a in WalletRules.quickAmountsP)
                    ChoiceChip(
                      label: Text(CurrencyFormatter.fromPaise(a)),
                      selected: _amountP == a,
                      onSelected: (_) => setState(() {
                        _amount.text = '${a ~/ 100}';
                        _error = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                bonus > 0
                    ? 'You get ${CurrencyFormatter.fromPaise(bonus)} extra '
                          '(${WalletRules.bonusPercent}% bonus, demo)'
                    : 'Add ₹1,000 or more to get ${WalletRules.bonusPercent}% '
                          'extra',
                style: TextStyle(
                  fontSize: 12.5,
                  color: bonus > 0
                      ? AppColors.successGreen
                      : AppColors.secondaryText,
                ),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: _amountP > 0
                    ? 'Add ${CurrencyFormatter.fromPaise(_amountP)}'
                    : 'Add Money',
                loading: busy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
