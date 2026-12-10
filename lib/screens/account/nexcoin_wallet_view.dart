import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/nexcoin_models.dart';
import '../../providers/wallet_provider.dart';
import '../../widgets/account/account_dialogs.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';

/// The real wallet: the customer's Nexcoins (backend `user/wallet`).
/// Coins are earned from referrals / order rewards, spent at checkout and can
/// be withdrawn to a bank account after admin approval. There is no top-up.
class NexcoinWalletView extends StatefulWidget {
  const NexcoinWalletView({super.key});

  @override
  State<NexcoinWalletView> createState() => _NexcoinWalletViewState();
}

class _NexcoinWalletViewState extends State<NexcoinWalletView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<WalletProvider>().loadFromServer();
    });
  }

  Future<void> _withdraw() async {
    final msg = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _WithdrawSheet(),
    );
    if (msg != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.watch<WalletProvider>();
    final s = w.settings;
    final summary = w.summary;
    final rupees = summary.available * s.redeemCoinValue;

    return NexstyloPageScaffold(
      header: HeaderIcons.settings,
      tab: NavTab.profile,
      onSettings: () => AccountDialogs.settings(context),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.primaryBlack,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nexcoins balance',
                style: TextStyle(color: AppColors.white, fontSize: 13),
              ),
              const SizedBox(height: 6),
              Text(
                formatCoins(summary.available),
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '≈ ${CurrencyFormatter.fromPaise((rupees * 100).round())} '
                'off your next order',
                style: const TextStyle(color: AppColors.white, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _stat('Earned', summary.totalEarned),
            _stat('Withdrawn', summary.totalWithdrawn),
            _stat('Cancelled', summary.totalCancelled),
          ],
        ),
        if (summary.pending > 0) ...[
          const SizedBox(height: 8),
          Text(
            '${formatCoins(summary.pending)} coins are locked and unlock '
            'after delivery.',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.secondaryText,
            ),
          ),
        ],
        const SizedBox(height: 14),
        PrimaryButton(
          label: s.withdrawEnabled
              ? 'Withdraw to bank'
              : 'Withdrawals unavailable',
          onPressed: s.withdrawEnabled ? _withdraw : null,
        ),
        const SizedBox(height: 16),
        _HowItWorks(settings: s),
        const SizedBox(height: 18),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Transactions',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            for (final f in const [
              (null, 'All'),
              ('credit', 'Credits'),
              ('debit', 'Debits'),
            ])
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: ChoiceChip(
                  label: Text(f.$2),
                  selected: w.typeFilter == f.$1,
                  onSelected: (_) => w.setTypeFilter(f.$1),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (w.loading && w.remoteTxns.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (w.loadError != null && w.remoteTxns.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              children: [
                Text(
                  w.loadError!,
                  style: const TextStyle(color: AppColors.discountRed),
                ),
                TextButton(
                  onPressed: w.loadFromServer,
                  child: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (w.remoteTxns.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'No transactions yet.',
              style: TextStyle(color: AppColors.secondaryText),
            ),
          )
        else
          for (final t in w.remoteTxns) _TxnTile(txn: t),
        if (w.hasMore)
          TextButton(
            onPressed: w.loading ? null : w.loadMore,
            child: Text(w.loading ? 'Loading…' : 'Load more'),
          ),
      ],
    );
  }

  Widget _stat(String label, num coins) => Expanded(
    child: Column(
      children: [
        Text(
          formatCoins(coins),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.secondaryText),
        ),
      ],
    ),
  );
}

class _TxnTile extends StatelessWidget {
  final NexcoinTxn txn;
  const _TxnTile({required this.txn});

  @override
  Widget build(BuildContext context) {
    final d = txn.createdAt;
    final date = d == null
        ? ''
        : '${d.day.toString().padLeft(2, '0')}/'
              '${d.month.toString().padLeft(2, '0')}/${d.year}';
    final inactive = const {
      'cancelled',
      'rejected',
      'failed',
    }.contains(txn.status);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  txn.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (date.isNotEmpty) date,
                    txn.statusLabel,
                    if (txn.payoutAmount != null)
                      '₹${formatCoins(txn.payoutAmount!)} payout',
                  ].join(' · '),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
                if (txn.remark != null)
                  Text(
                    txn.remark!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            '${txn.isCredit ? '+' : '−'}${formatCoins(txn.amount)}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              decoration: inactive ? TextDecoration.lineThrough : null,
              color: inactive
                  ? AppColors.secondaryText
                  : (txn.isCredit
                        ? AppColors.successGreen
                        : AppColors.primaryText),
            ),
          ),
        ],
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  final NexcoinSettings settings;
  const _HowItWorks({required this.settings});

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final lines = <String>[
      if (s.redeemEnabled)
        '1 coin = ₹${formatCoins(s.redeemCoinValue)} off at checkout'
            '${s.redeemMaxPercentOfOrder < 100 ? ' (up to ${formatCoins(s.redeemMaxPercentOfOrder)}% of the order)' : ''}',
      if (s.earnEnabled)
        'Earn ${formatCoins(s.earnCoinsPer100)} coins for every ₹100 you pay',
      'Earn coins when someone orders with your referral coupon',
      if (s.withdrawEnabled)
        'Withdraw from ${formatCoins(s.withdrawMinCoins)} coins at '
            '₹${formatCoins(s.withdrawCoinValue)} per coin, once a day',
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How Nexcoins work',
            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
          ),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '• $l',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.secondaryText,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WithdrawSheet extends StatefulWidget {
  const _WithdrawSheet();

  @override
  State<_WithdrawSheet> createState() => _WithdrawSheetState();
}

class _WithdrawSheetState extends State<_WithdrawSheet> {
  final _form = GlobalKey<FormState>();
  final _coins = TextEditingController();
  final _holder = TextEditingController();
  final _account = TextEditingController();
  final _ifsc = TextEditingController();
  final _bank = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_coins, _holder, _account, _ifsc, _bank]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final w = context.read<WalletProvider>();
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await w.withdraw(
      coins: num.parse(_coins.text.trim()),
      accountHolderName: _holder.text,
      accountNumber: _account.text,
      ifsc: _ifsc.text,
      bankName: _bank.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    Navigator.pop(context, 'Withdrawal request submitted for approval');
  }

  String? _req(String? v, String f) =>
      (v == null || v.trim().isEmpty) ? 'Enter $f' : null;

  @override
  Widget build(BuildContext context) {
    final w = context.watch<WalletProvider>();
    final s = w.settings;
    final coins = num.tryParse(_coins.text.trim()) ?? 0;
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
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Withdraw to bank',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Available: ${formatCoins(w.summary.available)} coins · '
                  'minimum ${formatCoins(s.withdrawMinCoins)} · one request '
                  'per day. Paid out after approval.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _coins,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  onChanged: (_) => setState(() => _error = null),
                  decoration: InputDecoration(
                    hintText: 'Coins to withdraw',
                    helperText: coins > 0
                        ? 'You receive ₹${formatCoins(coins * s.withdrawCoinValue)}'
                        : null,
                  ),
                  validator: (v) {
                    final n = num.tryParse((v ?? '').trim());
                    if (n == null || n <= 0) return 'Enter the coins';
                    if (n < s.withdrawMinCoins) {
                      return 'Minimum is ${formatCoins(s.withdrawMinCoins)} coins';
                    }
                    if (n > w.summary.available) return 'Not enough coins';
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _holder,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Account holder name',
                  ),
                  validator: (v) => _req(v, 'the account holder name'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _account,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: 'Account number'),
                  validator: (v) => (v ?? '').trim().length < 8
                      ? 'Enter a valid account number'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _ifsc,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 11,
                  decoration: const InputDecoration(
                    hintText: 'IFSC code',
                    counterText: '',
                  ),
                  validator: (v) => (v ?? '').trim().length != 11
                      ? 'IFSC must be 11 characters'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _bank,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(hintText: 'Bank name'),
                  validator: (v) => _req(v, 'the bank name'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.discountRed,
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Submit request',
                  loading: _busy,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
