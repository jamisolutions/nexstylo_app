/// Backend wallet = Nexcoins (reward coins), not money. Amounts are coins
/// (can be fractional); rupee values come from the public Nexcoins settings.
num _n(dynamic v) => v is num ? v : (num.tryParse('$v') ?? 0);

/// `GET nexcoins/settings` (public).
class NexcoinSettings {
  final bool redeemEnabled;

  /// Rupees one coin takes off an order at checkout.
  final num redeemCoinValue;
  final num redeemMaxPercentOfOrder;
  final num redeemMinOrderAmount;

  final bool earnEnabled;
  final num earnCoinsPer100;
  final num earnMinOrderAmount;
  final num earnMaxCoinsPerOrder;

  final bool withdrawEnabled;

  /// Rupees paid out per coin when withdrawing to a bank account.
  final num withdrawCoinValue;
  final num withdrawMinCoins;
  final num lockDays;

  const NexcoinSettings({
    this.redeemEnabled = true,
    this.redeemCoinValue = 1,
    this.redeemMaxPercentOfOrder = 100,
    this.redeemMinOrderAmount = 0,
    this.earnEnabled = false,
    this.earnCoinsPer100 = 0,
    this.earnMinOrderAmount = 0,
    this.earnMaxCoinsPerOrder = 0,
    this.withdrawEnabled = true,
    this.withdrawCoinValue = 1,
    this.withdrawMinCoins = 100,
    this.lockDays = 7,
  });

  factory NexcoinSettings.fromJson(Map<String, dynamic> j) {
    Map<String, dynamic> m(String k) =>
        j[k] is Map ? Map<String, dynamic>.from(j[k] as Map) : const {};
    final r = m('redeem'), e = m('earn'), w = m('withdraw');
    return NexcoinSettings(
      redeemEnabled: r['enabled'] != false,
      redeemCoinValue: r['coinValue'] == null ? 1 : _n(r['coinValue']),
      redeemMaxPercentOfOrder: r['maxPercentOfOrder'] == null
          ? 100
          : _n(r['maxPercentOfOrder']),
      redeemMinOrderAmount: _n(r['minOrderAmount']),
      earnEnabled: e['enabled'] == true,
      earnCoinsPer100: _n(e['coinsPer100']),
      earnMinOrderAmount: _n(e['minOrderAmount']),
      earnMaxCoinsPerOrder: _n(e['maxCoinsPerOrder']),
      withdrawEnabled: w['enabled'] != false,
      withdrawCoinValue: w['coinValue'] == null ? 1 : _n(w['coinValue']),
      withdrawMinCoins: w['minCoins'] == null ? 100 : _n(w['minCoins']),
      lockDays: j['lockDays'] == null ? 7 : _n(j['lockDays']),
    );
  }
}

/// `summary` of `GET user/wallet` (the user's `wallet`).
class WalletSummary {
  final num available;
  final num pending;
  final num totalEarned;
  final num totalWithdrawn;
  final num totalCancelled;
  const WalletSummary({
    this.available = 0,
    this.pending = 0,
    this.totalEarned = 0,
    this.totalWithdrawn = 0,
    this.totalCancelled = 0,
  });

  factory WalletSummary.fromJson(Map<String, dynamic> j) => WalletSummary(
    available: _n(j['availableBalance']),
    pending: _n(j['pendingBalance']),
    totalEarned: _n(j['totalEarned']),
    totalWithdrawn: _n(j['totalWithdrawn']),
    totalCancelled: _n(j['totalCancelled']),
  );
}

/// One row of `transactions[]`.
class NexcoinTxn {
  final String id;
  final bool isCredit;
  final String source;
  final String status;
  final num amount; // coins
  final num? payoutAmount; // rupees, withdrawals only
  final DateTime? createdAt;
  final String? orderRef; // delivery_id of the order, when linked
  final String? remark;

  const NexcoinTxn({
    required this.id,
    required this.isCredit,
    required this.source,
    required this.status,
    required this.amount,
    this.payoutAmount,
    this.createdAt,
    this.orderRef,
    this.remark,
  });

  factory NexcoinTxn.fromJson(Map<String, dynamic> j) => NexcoinTxn(
    id: '${j['_id'] ?? ''}',
    isCredit: '${j['type']}' == 'credit',
    source: '${j['source'] ?? ''}',
    status: '${j['status'] ?? ''}',
    amount: _n(j['amount']),
    payoutAmount: j['payoutAmount'] == null ? null : _n(j['payoutAmount']),
    createdAt: DateTime.tryParse('${j['createdAt'] ?? ''}')?.toLocal(),
    orderRef: '${j['delivery_id'] ?? ''}'.isEmpty
        ? null
        : '${j['delivery_id']}',
    remark: '${j['adminRemark'] ?? ''}'.isEmpty ? null : '${j['adminRemark']}',
  );

  String get title {
    final base = switch (source) {
      'referral' => 'Referral reward',
      'order_reward' => 'Reward on your order',
      'withdrawal' => 'Withdrawal to bank',
      'checkout_redemption' => 'Coins used at checkout',
      'checkout_refund' => 'Coins returned',
      'reward_reversal' => 'Reward taken back',
      'admin_adjustment' => 'Adjustment by NEXSTYLO',
      _ => 'Wallet entry',
    };
    return orderRef == null ? base : '$base · #$orderRef';
  }

  String get statusLabel => switch (status) {
    'processing' => 'Processing',
    'locked' => 'Locked',
    'completed' => 'Completed',
    'cancelled' => 'Cancelled',
    'returned' => 'Returned',
    'pending_admin' => 'Awaiting approval',
    'approved' => 'Approved',
    'rejected' => 'Rejected',
    'failed' => 'Failed',
    _ => status,
  };
}

/// Formats coins without a trailing ".0" (fractions kept to 2 places).
String formatCoins(num v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
}

extension NexcoinRedemption on NexcoinSettings {
  /// Estimate of what `make-payment {useCoins:true}` will take off an order
  /// of [orderTotalP] paise given [balance] coins (mirrors the server's
  /// `computeRedemption`; the server's figure is the one charged).
  /// Returns `(coins, discountP)`.
  (num, int) redemptionFor(int orderTotalP, num balance) {
    final total = orderTotalP / 100;
    if (!redeemEnabled ||
        redeemCoinValue <= 0 ||
        total <= 0 ||
        total < redeemMinOrderAmount) {
      return (0, 0);
    }
    final cap = total * redeemMaxPercentOfOrder / 100;
    var coins = [
      balance.floor(),
      (cap / redeemCoinValue).floor(),
    ].reduce((a, b) => a < b ? a : b);
    final remainder = total - coins * redeemCoinValue;
    if (remainder > 0 && remainder < 1) {
      coins = ((total - 1) / redeemCoinValue).floor();
    }
    if (coins < 0) coins = 0;
    return (coins, (coins * redeemCoinValue * 100).round());
  }
}
