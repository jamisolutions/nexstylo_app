/// What a wallet entry came from. All entries are simulated demo money.
enum WalletTxnSource {
  addMoney,
  bonus,
  coinRedemption,
  orderPayment,
  refund,
  welcome,
}

extension WalletTxnSourceX on WalletTxnSource {
  String get label => switch (this) {
    WalletTxnSource.addMoney => 'Money added (demo)',
    WalletTxnSource.bonus => '5% extra bonus',
    WalletTxnSource.coinRedemption => 'Coins redeemed',
    WalletTxnSource.orderPayment => 'Paid for order',
    WalletTxnSource.refund => 'Refund to wallet',
    WalletTxnSource.welcome => 'Welcome credit',
  };

  bool get isCredit => this != WalletTxnSource.orderPayment;
}

/// A single simulated wallet transaction. Amounts are integer paise.
class WalletTransaction {
  final String id;
  final WalletTxnSource source;
  final int amountP;
  final DateTime date;
  final String? reference;

  const WalletTransaction({
    required this.id,
    required this.source,
    required this.amountP,
    required this.date,
    this.reference,
  });

  bool get isCredit => source.isCredit;

  String get title =>
      reference == null ? source.label : '${source.label} · #$reference';

  Map<String, dynamic> toJson() => {
    'id': id,
    'source': source.name,
    'amountP': amountP,
    'date': date.toIso8601String(),
    'reference': reference,
  };

  factory WalletTransaction.fromJson(Map<String, dynamic> j) =>
      WalletTransaction(
        id: j['id'] as String,
        source: WalletTxnSource.values.byName(j['source'] as String),
        amountP: j['amountP'] as int,
        date: DateTime.parse(j['date'] as String),
        reference: j['reference'] as String?,
      );
}

/// Configurable demo wallet rules.
class WalletRules {
  WalletRules._();

  static const int minAddP = 10000; // ₹100
  static const int maxAddP = 1000000; // ₹10,000 per top-up
  static const int maxBalanceP = 5000000; // ₹50,000 wallet limit

  /// "Get 5% extra on adding ₹1,000 or more" (bonus capped at ₹250).
  static const int bonusThresholdP = 100000;
  static const int bonusPercent = 5;
  static const int maxBonusP = 25000;

  /// Coins redeem in blocks of 100; 100 coins = ₹10.
  static const int coinBlock = 100;
  static const int paisePerCoin = 10;

  /// 1 coin earned per ₹100 paid on an order.
  static const int paisePerEarnedCoin = 10000;

  static const List<int> quickAmountsP = [50000, 100000, 200000, 500000];

  static int bonusFor(int amountP) {
    if (amountP < bonusThresholdP) return 0;
    final b = (amountP * bonusPercent / 100).round();
    return b > maxBonusP ? maxBonusP : b;
  }
}
