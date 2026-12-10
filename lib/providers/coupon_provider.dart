import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/mock_coupons.dart';
import '../models/checkout_model.dart';
import '../models/coupon_model.dart';

enum CouponState { available, used, expired }

enum CouponFilter { all, available, used, expired }

extension CouponFilterX on CouponFilter {
  String get label => switch (this) {
    CouponFilter.all => 'All',
    CouponFilter.available => 'Available',
    CouponFilter.used => 'Used',
    CouponFilter.expired => 'Expired',
  };
}

/// The customer's coupon wallet. Tracks which single-use coupons have been
/// used (only after a successful simulated order) and registers that rule
/// with [PricingService] so the cart and checkout honour it too.
class CouponProvider extends ChangeNotifier {
  static const _prefsKey = 'nexstylo_used_coupons_v1';

  final Map<String, DateTime> _used = seedUsedCoupons();
  CouponFilter _filter = CouponFilter.all;

  /// Clock override for tests.
  DateTime Function() clock = DateTime.now;

  /// Remote mode: the backend has no customer coupon list, so the wallet
  /// shows no demo coupons (coupons are typed in and checked server-side).
  final bool remote;

  CouponProvider({this.remote = false}) {
    PricingService.usageGate = (c) =>
        isUsed(c.code) ? 'You have already used ${c.code}' : null;
  }

  List<Coupon> get coupons => remote ? const [] : kAccountCoupons;
  CouponFilter get filter => _filter;

  bool isUsed(String code) {
    final c = findCoupon(code);
    return c != null && c.singleUse && _used.containsKey(c.code);
  }

  DateTime? usedOn(String code) => _used[code];

  CouponState stateOf(Coupon c) {
    if (isUsed(c.code)) return CouponState.used;
    if (c.isExpiredAt(clock())) return CouponState.expired;
    return CouponState.available;
  }

  int countFor(CouponFilter f) => _matching(f).length;

  List<Coupon> _matching(CouponFilter f) {
    return coupons.where((c) {
      final s = stateOf(c);
      return switch (f) {
        CouponFilter.all => true,
        CouponFilter.available => s == CouponState.available,
        CouponFilter.used => s == CouponState.used,
        CouponFilter.expired => s == CouponState.expired,
      };
    }).toList();
  }

  /// Available first, then used, then expired.
  List<Coupon> get visible {
    final list = _matching(_filter);
    list.sort((a, b) => stateOf(a).index.compareTo(stateOf(b).index));
    return list;
  }

  void setFilter(CouponFilter f) {
    if (f == _filter) return;
    _filter = f;
    notifyListeners();
  }

  /// Marks [code] used after a successful simulated order.
  Future<void> markUsed(String? code) async {
    if (code == null) return;
    final c = findCoupon(code);
    if (c == null || !c.singleUse || _used.containsKey(c.code)) return;
    _used[c.code] = clock();
    notifyListeners();
    await _persist();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _used
        ..clear()
        ..addAll(j.map((k, v) => MapEntry(k, DateTime.parse(v as String))));
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode(_used.map((k, v) => MapEntry(k, v.toIso8601String()))),
    );
  }
}
