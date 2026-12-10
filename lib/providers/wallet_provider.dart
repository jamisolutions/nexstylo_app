import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/utils/currency_formatter.dart';
import '../models/nexcoin_models.dart';
import '../data/mock_wallet.dart';
import '../models/user_model.dart';
import '../models/wallet_transaction_model.dart';

/// Result of a simulated wallet operation.
class WalletResult {
  final bool success;
  final String message;
  const WalletResult(this.success, this.message);
}

/// Simulated Nexstylo Wallet: demo balance, reward coins and history.
/// No payment app, bank or gateway is contacted and the balance has no
/// monetary value. Amounts are integer paise.
class WalletProvider extends ChangeNotifier {
  WalletProvider({this.remote = false, ApiClient? api}) : _api = api;

  /// Remote mode: the wallet is the backend's Nexcoins wallet (`user/wallet`,
  /// `user/wallet/withdraw`, `nexcoins/settings`). The demo members of this
  /// class (add money, redeem, pay with wallet) are not used.
  final bool remote;
  final ApiClient? _api;
  ApiClient get _client => _api ?? ApiClient.instance;

  NexcoinSettings settings = const NexcoinSettings();
  WalletSummary summary = const WalletSummary();
  final List<NexcoinTxn> remoteTxns = [];
  num totalCompletedCredits = 0;
  int _page = 1;
  int _totalPages = 1;
  String? typeFilter; // null | credit | debit
  bool loading = false;
  String? loadError;

  bool get hasMore => _page < _totalPages;

  Future<void> _fetch({required bool reset}) async {
    final res = await _client.get(
      'user/wallet',
      query: {
        'page': reset ? 1 : _page + 1,
        'limit': 20,
        if (typeFilter != null) 'type': typeFilter,
      },
    );
    final j = res.map;
    if (reset) {
      remoteTxns.clear();
      if (j['summary'] is Map) {
        summary = WalletSummary.fromJson(
          Map<String, dynamic>.from(j['summary'] as Map),
        );
      }
      final st = j['statistics'];
      totalCompletedCredits = st is Map && st['totalCompletedCredits'] is num
          ? st['totalCompletedCredits'] as num
          : 0;
    }
    remoteTxns.addAll([
      for (final t
          in (j['transactions'] is List ? j['transactions'] as List : const []))
        if (t is Map) NexcoinTxn.fromJson(Map<String, dynamic>.from(t)),
    ]);
    final pg = j['pagination'];
    _page = pg is Map && pg['currentPage'] is num
        ? (pg['currentPage'] as num).toInt()
        : 1;
    _totalPages = pg is Map && pg['totalPages'] is num
        ? (pg['totalPages'] as num).toInt()
        : 1;
  }

  /// Loads the Nexcoins rules and the wallet summary + first page of entries.
  Future<void> loadFromServer() async {
    if (!remote) return;
    loading = true;
    loadError = null;
    notifyListeners();
    try {
      try {
        final s = await _client.get('nexcoins/settings');
        settings = NexcoinSettings.fromJson(s.map);
      } on ApiException {
        // Keep the defaults; the wallet itself is more important.
      }
      await _fetch(reset: true);
    } on ApiException catch (e) {
      loadError = e.message;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (!remote || !hasMore || loading) return;
    loading = true;
    notifyListeners();
    try {
      await _fetch(reset: false);
    } on ApiException catch (e) {
      loadError = e.message;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> setTypeFilter(String? type) async {
    typeFilter = type;
    loading = true;
    notifyListeners();
    try {
      await _fetch(reset: true);
    } on ApiException catch (e) {
      loadError = e.message;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// `POST user/wallet/withdraw` — [coins] are debited at once and paid out
  /// after admin approval. Returns an error message, or null on success.
  Future<String?> withdraw({
    required num coins,
    required String accountHolderName,
    required String accountNumber,
    required String ifsc,
    required String bankName,
  }) async {
    try {
      await _client.post(
        'user/wallet/withdraw',
        body: {
          'amount': coins,
          'accountHolderName': accountHolderName.trim(),
          'accountNumber': accountNumber.trim(),
          'ifsc': ifsc.trim().toUpperCase(),
          'bankName': bankName.trim(),
        },
      );
    } on ApiException catch (e) {
      return e.message;
    }
    await loadFromServer();
    return null;
  }

  /// Signed out: forget the account's wallet.
  void resetAccount() {
    summary = const WalletSummary();
    remoteTxns.clear();
    typeFilter = null;
    _page = 1;
    _totalPages = 1;
    notifyListeners();
  }

  static const _prefsKey = 'nexstylo_wallet_v1';

  /// Simulated processing delay (tests set this to zero).
  static Duration simulatedDelay = const Duration(milliseconds: 800);

  int _balanceP = kInitialWalletBalanceP;
  int _points = kInitialRewardPoints;
  final List<WalletTransaction> _txns = seedWalletTransactions(DateTime.now());
  bool _busy = false;
  int _seq = 0;

  /// Remote: the rupee value of the spendable coins at the checkout rate.
  int get balanceP => remote
      ? (summary.available * settings.redeemCoinValue * 100).round()
      : _balanceP;
  int get rewardPoints => remote ? summary.available.floor() : _points;
  bool get isBusy => _busy;
  MembershipTier get tier => MembershipTierX.forPoints(_points);

  /// Newest first.
  List<WalletTransaction> get transactions {
    final indexed = List.generate(_txns.length, (i) => (i, _txns[i]));
    indexed.sort((a, b) {
      final byDate = b.$2.date.compareTo(a.$2.date);
      return byDate != 0 ? byDate : b.$1.compareTo(a.$1);
    });
    return [for (final e in indexed) e.$2];
  }

  /// Wallet value of all currently redeemable coins.
  int get redeemableCoins => _points - _points % WalletRules.coinBlock;

  String _id() => 'wt_${DateTime.now().microsecondsSinceEpoch}_${_seq++}';

  void _record(WalletTxnSource source, int amountP, {String? reference}) {
    _txns.add(
      WalletTransaction(
        id: _id(),
        source: source,
        amountP: amountP,
        date: DateTime.now(),
        reference: reference,
      ),
    );
  }

  /// Validates a top-up amount; returns an error or null.
  String? validateAddAmount(int amountP) {
    if (amountP < WalletRules.minAddP) {
      return 'Minimum amount is '
          '${CurrencyFormatter.fromPaise(WalletRules.minAddP)}';
    }
    if (amountP > WalletRules.maxAddP) {
      return 'Maximum amount is '
          '${CurrencyFormatter.fromPaise(WalletRules.maxAddP)} per top-up';
    }
    final bonus = WalletRules.bonusFor(amountP);
    if (_balanceP + amountP + bonus > WalletRules.maxBalanceP) {
      return 'Wallet limit is '
          '${CurrencyFormatter.fromPaise(WalletRules.maxBalanceP)}';
    }
    return null;
  }

  /// Adds simulated money (plus the 5% bonus when eligible).
  Future<WalletResult> addMoney(int amountP) async {
    if (_busy) return const WalletResult(false, 'Please wait…');
    final error = validateAddAmount(amountP);
    if (error != null) return WalletResult(false, error);
    _busy = true;
    notifyListeners();
    await Future<void>.delayed(simulatedDelay);
    final bonus = WalletRules.bonusFor(amountP);
    _balanceP += amountP;
    _record(WalletTxnSource.addMoney, amountP);
    if (bonus > 0) {
      _balanceP += bonus;
      _record(WalletTxnSource.bonus, bonus);
    }
    _busy = false;
    notifyListeners();
    await _persist();
    final extra = bonus > 0
        ? ' + ${CurrencyFormatter.fromPaise(bonus)} bonus'
        : '';
    return WalletResult(
      true,
      '${CurrencyFormatter.fromPaise(amountP)}$extra added (demo money)',
    );
  }

  /// Converts coins into demo wallet balance (blocks of 100).
  Future<WalletResult> redeemCoins(int coins) async {
    if (_busy) return const WalletResult(false, 'Please wait…');
    if (coins <= 0 || coins % WalletRules.coinBlock != 0) {
      return const WalletResult(false, 'Redeem coins in multiples of 100');
    }
    if (coins > _points) {
      return const WalletResult(false, 'Not enough coins');
    }
    final valueP = coins * WalletRules.paisePerCoin;
    if (_balanceP + valueP > WalletRules.maxBalanceP) {
      return const WalletResult(false, 'Wallet limit reached');
    }
    _busy = true;
    notifyListeners();
    await Future<void>.delayed(simulatedDelay);
    _points -= coins;
    _balanceP += valueP;
    _record(WalletTxnSource.coinRedemption, valueP);
    _busy = false;
    notifyListeners();
    await _persist();
    return WalletResult(
      true,
      '$coins coins redeemed for ${CurrencyFormatter.fromPaise(valueP)}',
    );
  }

  bool canPay(int amountP) => amountP > 0 && amountP <= _balanceP;

  /// Debits a simulated order payment. Never goes negative.
  Future<bool> payForOrder(int amountP, String orderId) async {
    if (!canPay(amountP)) return false;
    _balanceP -= amountP;
    _record(WalletTxnSource.orderPayment, amountP, reference: orderId);
    notifyListeners();
    await _persist();
    return true;
  }

  /// Credits a simulated refund for a cancelled wallet-paid order.
  Future<void> refundOrder(int amountP, String orderId) async {
    if (amountP <= 0) return;
    _balanceP += amountP;
    _record(WalletTxnSource.refund, amountP, reference: orderId);
    notifyListeners();
    await _persist();
  }

  /// Earns 1 coin per ₹100 paid on an order.
  Future<int> earnForOrder(int paidP) async {
    final coins = paidP ~/ WalletRules.paisePerEarnedCoin;
    if (coins <= 0) return 0;
    _points += coins;
    notifyListeners();
    await _persist();
    return coins;
  }

  // ---- Persistence --------------------------------------------------------

  Future<void> load() async {
    if (remote) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _balanceP = (j['balanceP'] as int).clamp(0, WalletRules.maxBalanceP);
      _points = (j['points'] as int).clamp(0, 1 << 30);
      _txns
        ..clear()
        ..addAll(
          (j['txns'] as List).map(
            (t) => WalletTransaction.fromJson(t as Map<String, dynamic>),
          ),
        );
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _persist() async {
    if (remote) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode({
        'balanceP': _balanceP,
        'points': _points,
        'txns': _txns.map((t) => t.toJson()).toList(),
      }),
    );
  }
}
