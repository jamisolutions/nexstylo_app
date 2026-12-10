import '../models/wallet_transaction_model.dart';

/// Initial simulated wallet balance (₹500) — demo money with no cash value.
const int kInitialWalletBalanceP = 50000;

/// Initial reward points shown on the membership card.
const int kInitialRewardPoints = 2450;

/// Seed transaction history, relative to first launch.
List<WalletTransaction> seedWalletTransactions(DateTime now) => [
  WalletTransaction(
    id: 'wt_seed_2',
    source: WalletTxnSource.refund,
    amountP: 20000,
    date: now.subtract(const Duration(days: 6, hours: 3)),
    reference: 'NEX202409150678',
  ),
  WalletTransaction(
    id: 'wt_seed_1',
    source: WalletTxnSource.welcome,
    amountP: 30000,
    date: now.subtract(const Duration(days: 20)),
  ),
];
