import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/wallet_transaction_model.dart';

/// Light purple wallet card: label, large balance and a wallet illustration.
class WalletBalanceCard extends StatelessWidget {
  final int balanceP;
  const WalletBalanceCard({super.key, required this.balanceP});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
      decoration: BoxDecoration(
        color: AppColors.lightPurple,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: AppColors.successGreen,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 15,
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: Text(
                        'NEXSTYLO Wallet',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    CurrencyFormatter.fromPaise(balanceP),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Available Balance · demo money',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          const _WalletIllustration(),
        ],
      ),
    );
  }
}

class _WalletIllustration extends StatelessWidget {
  const _WalletIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 84,
      height: 72,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              width: 70,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.walletPurple.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          Positioned(
            right: 10,
            bottom: 4,
            child: Container(
              width: 70,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.walletPurple,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 8),
              child: Container(
                width: 22,
                height: 16,
                decoration: BoxDecoration(
                  color: AppColors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(5),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.walletPurple,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Stacked gold coins (reward illustrations).
class CoinStack extends StatelessWidget {
  final double size;
  const CoinStack({super.key, this.size = 30});

  @override
  Widget build(BuildContext context) {
    Widget coin(double s) => Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        color: AppColors.membershipGold,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFF7CF63), width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        '₹',
        style: TextStyle(
          fontSize: s * 0.45,
          fontWeight: FontWeight.w800,
          color: AppColors.white,
        ),
      ),
    );
    return SizedBox(
      width: size * 1.9,
      height: size * 1.7,
      child: Stack(
        children: [
          Positioned(right: 0, top: 0, child: coin(size)),
          Positioned(left: 0, bottom: 0, child: coin(size * 0.9)),
        ],
      ),
    );
  }
}

/// "Get 5% extra · On adding ₹1,000 or more" banner (configurable rule).
class RewardOfferBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  const RewardOfferBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.lightOrange,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.offerOrange,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const CoinStack(size: 26),
            ],
          ),
        ),
      ),
    );
  }
}

/// One row of wallet history.
class WalletTransactionTile extends StatelessWidget {
  final WalletTransaction txn;
  const WalletTransactionTile({super.key, required this.txn});

  @override
  Widget build(BuildContext context) {
    final credit = txn.isCredit;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: credit ? AppColors.lightGreen : AppColors.lightPink,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              credit ? Icons.south_west_rounded : Icons.north_east_rounded,
              size: 18,
              color: credit ? AppColors.successGreen : AppColors.discountRed,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  txn.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormatter.dMonYTime(txn.date),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${credit ? '+' : '−'}${CurrencyFormatter.fromPaise(txn.amountP)}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: credit ? AppColors.successGreen : AppColors.discountRed,
            ),
          ),
        ],
      ),
    );
  }
}
