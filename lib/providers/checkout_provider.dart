import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../data/mock_addresses.dart';
import '../data/mock_coupons.dart';
import '../models/address_model.dart';
import '../models/cart_item_model.dart';
import '../models/checkout_model.dart';
import '../models/coupon_model.dart';
import '../models/nexcoin_models.dart';
import '../models/combo_models.dart';
import 'cart_provider.dart';
import 'combo_provider.dart';

/// Selectable mock payment methods (no real payment data is collected).
const List<PaymentMethod> kPaymentMethods = [
  PaymentMethod(
    id: 'upi',
    title: 'UPI',
    subtitle: 'Pay instantly with any UPI app',
    icon: Icons.qr_code_2_rounded,
    orderLabel: 'UPI (GPay)',
    recommended: true,
  ),
  PaymentMethod(
    id: 'card',
    title: 'Credit / Debit Card',
    subtitle: 'Visa, Mastercard, RuPay & more',
    icon: Icons.credit_card_rounded,
    orderLabel: 'Credit Card',
  ),
  PaymentMethod(
    id: 'netbanking',
    title: 'Net Banking',
    subtitle: 'All major banks',
    icon: Icons.account_balance_rounded,
    orderLabel: 'Net Banking',
  ),
  PaymentMethod(
    id: 'cod',
    title: 'Cash on Delivery (COD)',
    subtitle: 'Pay at your doorstep',
    icon: Icons.payments_outlined,
    orderLabel: 'COD',
  ),
  PaymentMethod(
    id: 'wallet',
    title: 'Wallets',
    subtitle: 'Amazon Pay, Mobikwik & more',
    icon: Icons.account_balance_wallet_outlined,
    orderLabel: 'Wallet',
  ),
];

/// Holds all transient checkout state: items being purchased, selected address,
/// payment method, coupon, delivery instructions and the current step.
///
/// It also owns the saved address book shared by Cart, Checkout, Saved
/// Addresses and the exchange / return pickup step. The book starts with
/// fictional sample addresses and is kept on this device only.
class CheckoutProvider extends ChangeNotifier {
  static const _addressKey = 'nexstylo_addresses_v1';

  /// Remote mode: the address book is the account's `address[]` on the
  /// backend (`get-user-details`, `add-new-address`, `update-user-address`).
  /// The backend has no delete and no "default" flag, so the default is
  /// remembered on this device and delete is unavailable.
  final bool remote;
  final ApiClient? _api;
  ApiClient get _client => _api ?? ApiClient.instance;
  static const _defaultKey = 'nexstylo_default_address_v1';

  late final List<Address> _addresses = remote ? [] : List.of(kMockAddresses);
  final List<CartItem> _checkoutItems = [];

  String? _selectedAddressId;
  String _paymentMethodId = 'upi';
  String _deliveryInstructions = '';
  Coupon? _coupon;
  int _currentStep = 0;
  bool _isPlacing = false;

  CheckoutProvider({this.remote = false, ApiClient? api}) : _api = api {
    if (_addresses.isNotEmpty) {
      _selectedAddressId = _addresses
          .firstWhere((a) => a.isDefault, orElse: () => _addresses.first)
          .id;
    }
  }

  /// True while the address book is being fetched (remote mode).
  bool addressesLoading = false;

  /// Replaces the address book with the account's (`GET get-user-details`).
  Future<String?> loadAddressesFromServer() async {
    if (!remote) return null;
    addressesLoading = true;
    notifyListeners();
    try {
      final res = await _client.get('get-user-details');
      await _applyServerAddresses(res.map['address']);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } finally {
      addressesLoading = false;
      notifyListeners();
    }
  }

  Future<void> _applyServerAddresses(dynamic raw) async {
    final prefs = await SharedPreferences.getInstance();
    final savedDefault = prefs.getString(_defaultKey);
    final rows = [
      for (final e in (raw is List ? raw : const []))
        if (e is Map) Map<String, dynamic>.from(e),
    ];
    final defaultId = rows.any((r) => '${r['_id']}' == savedDefault)
        ? savedDefault
        : (rows.isEmpty ? null : '${rows.first['_id']}');
    _addresses
      ..clear()
      ..addAll([
        for (final r in rows)
          Address.fromApi(r, isDefault: '${r['_id']}' == defaultId),
      ]);
    if (!_addresses.any((a) => a.id == _selectedAddressId)) {
      _selectedAddressId = defaultId;
    }
  }

  /// Signed out: forget the account's addresses and checkout selection.
  void resetAccount() {
    _addresses.clear();
    _selectedAddressId = null;
    _checkoutItems.clear();
    notifyListeners();
  }

  /// Creates ([isNew]) or edits an address on the server and returns an error
  /// message, or null on success. In demo mode it only changes local state.
  Future<String?> saveAddress(
    Address address, {
    required bool isNew,
    bool select = true,
  }) async {
    if (!remote) {
      isNew ? addAddress(address, select: select) : updateAddress(address);
      return null;
    }
    try {
      final res = isNew
          ? await _client.post('add-new-address', body: address.toApi())
          : await _client.post(
              'update-user-address',
              body: {...address.toApi(), 'addressId': address.id},
            );
      final before = {for (final a in _addresses) a.id};
      await _applyServerAddresses(res.map['address']);
      if (isNew) {
        // The new entry is the one the server appended.
        final created = _addresses.where((a) => !before.contains(a.id));
        if (created.isNotEmpty && (select || _selectedAddressId == null)) {
          _selectedAddressId = created.last.id;
        }
      }
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  // ---- Getters ------------------------------------------------------------

  List<Address> get addresses => List.unmodifiable(_addresses);
  List<CartItem> get checkoutItems => List.unmodifiable(_checkoutItems);
  String? get selectedAddressId => _selectedAddressId;
  String get paymentMethodId => _paymentMethodId;
  String get deliveryInstructions => _deliveryInstructions;
  Coupon? get coupon => _coupon;
  int get currentStep => _currentStep;
  bool get isPlacing => _isPlacing;

  Address? get selectedAddress {
    for (final a in _addresses) {
      if (a.id == _selectedAddressId) return a;
    }
    return _addresses.isNotEmpty ? _addresses.first : null;
  }

  PaymentMethod get selectedPaymentMethod => kPaymentMethods.firstWhere(
    (m) => m.id == _paymentMethodId,
    orElse: () => kPaymentMethods.first,
  );

  /// Combos in this checkout (remote bag only; a coupon never applies).
  List<CartCombo> _combos = const [];
  List<CartCombo> get comboLines => _combos;

  PriceBreakdown get breakdown =>
      PricingService.calculate(
        _checkoutItems,
        coupon: _coupon,
        chargeShipping: !remote,
      ).withCombos(
        priceP: _combos.fold(0, (a, c) => a + c.linePriceP),
        listP: _combos.fold(0, (a, c) => a + c.lineListP),
        units: _combos.fold(0, (a, c) => a + c.quantity),
      );

  // ---- Nexcoins (remote) --------------------------------------------------

  bool _useCoins = false;
  bool get useCoins => _useCoins;

  void setUseCoins(bool value) {
    _useCoins = value;
    notifyListeners();
  }

  /// Estimated coins / paise the server will take off with `useCoins`.
  (num, int) coinRedemption(NexcoinSettings settings, num balance) => _useCoins
      ? settings.redemptionFor(breakdown.totalPayableP, balance)
      : (0, 0);

  // ---- Flow entry points --------------------------------------------------

  /// Start checkout for the whole cart, carrying over its coupon.
  void startFromCart(CartProvider cart, {ComboProvider? combos}) {
    _combos = combos == null ? const [] : List.of(combos.cart);
    _checkoutItems
      ..clear()
      ..addAll(
        cart.items.map(
          (i) => CartItem(
            product: i.product,
            color: i.color,
            size: i.size,
            quantity: i.quantity,
          ),
        ),
      );
    _coupon = cart.appliedCoupon;
    _selectedAddressId = defaultAddress?.id ?? _selectedAddressId;
    _currentStep = 0;
    _isPlacing = false;
    notifyListeners();
  }

  /// Start checkout for a single "Buy Now" item.
  void startBuyNow(CartItem item) {
    _combos = const [];
    _checkoutItems
      ..clear()
      ..add(
        CartItem(
          product: item.product,
          color: item.color,
          size: item.size,
          quantity: item.quantity,
        ),
      );
    _coupon = null;
    _selectedAddressId = defaultAddress?.id ?? _selectedAddressId;
    _currentStep = 0;
    _isPlacing = false;
    notifyListeners();
  }

  // ---- Step navigation ----------------------------------------------------

  void goToStep(int step) {
    _currentStep = step.clamp(0, 2);
    notifyListeners();
  }

  // ---- Selections ---------------------------------------------------------

  void selectAddress(String id) {
    _selectedAddressId = id;
    notifyListeners();
  }

  void selectPayment(String id) {
    _paymentMethodId = id;
    notifyListeners();
  }

  void setDeliveryInstructions(String value) {
    _deliveryInstructions = value;
  }

  /// Adds an address. Checkout selects it; Saved Addresses passes
  /// `select: false`. The first address becomes the default.
  void addAddress(Address address, {bool select = true}) {
    final makeDefault = _addresses.isEmpty || address.isDefault;
    if (makeDefault) _clearDefault();
    _addresses.add(address.copyWith(isDefault: makeDefault));
    if (select || _selectedAddressId == null) _selectedAddressId = address.id;
    notifyListeners();
    _persistAddresses();
  }

  void updateAddress(Address address) {
    final idx = _addresses.indexWhere((a) => a.id == address.id);
    if (idx != -1) {
      _addresses[idx] = address.copyWith(isDefault: _addresses[idx].isDefault);
      notifyListeners();
      _persistAddresses();
    }
  }

  Address? get defaultAddress {
    for (final a in _addresses) {
      if (a.isDefault) return a;
    }
    return _addresses.isNotEmpty ? _addresses.first : null;
  }

  void _clearDefault() {
    for (var i = 0; i < _addresses.length; i++) {
      if (_addresses[i].isDefault) {
        _addresses[i] = _addresses[i].copyWith(isDefault: false);
      }
    }
  }

  /// Makes [id] the default address used by future checkout sessions.
  void setDefaultAddress(String id) {
    final idx = _addresses.indexWhere((a) => a.id == id);
    if (idx == -1 || _addresses[idx].isDefault) return;
    _clearDefault();
    _addresses[idx] = _addresses[idx].copyWith(isDefault: true);
    _selectedAddressId = id;
    notifyListeners();
    _persistAddresses();
  }

  /// Whether the backend lets the customer delete saved addresses (it does
  /// not: only add and edit exist).
  bool get canDeleteAddresses => !remote;

  /// Deletes an address. The last remaining address cannot be deleted.
  /// Placed orders keep their own address snapshot and are unaffected.
  bool deleteAddress(String id) {
    if (remote || _addresses.length <= 1) return false;
    final idx = _addresses.indexWhere((a) => a.id == id);
    if (idx == -1) return false;
    final wasDefault = _addresses[idx].isDefault;
    _addresses.removeAt(idx);
    if (wasDefault) {
      _addresses[0] = _addresses[0].copyWith(isDefault: true);
    }
    if (_selectedAddressId == id) _selectedAddressId = defaultAddress?.id;
    notifyListeners();
    _persistAddresses();
    return true;
  }

  Future<void> loadAddresses() async {
    if (remote) return; // loadAddressesFromServer() runs once signed in
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_addressKey);
    if (raw == null) return;
    try {
      final list = (jsonDecode(raw) as List)
          .map((a) => Address.fromJson(a as Map<String, dynamic>))
          .toList();
      if (list.isEmpty) return;
      _addresses
        ..clear()
        ..addAll(list);
      _selectedAddressId = defaultAddress?.id;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _persistAddresses() async {
    final prefs = await SharedPreferences.getInstance();
    if (remote) {
      final d = defaultAddress;
      if (d != null) await prefs.setString(_defaultKey, d.id);
      return;
    }
    await prefs.setString(
      _addressKey,
      jsonEncode(_addresses.map((a) => a.toJson()).toList()),
    );
  }

  // ---- Coupons (reuses the mock coupon rules) -----------------------------

  CouponResult applyCoupon(String code) {
    final coupon = findCoupon(code);
    if (coupon == null) {
      return const CouponResult(false, 'Invalid coupon code');
    }
    if (_coupon != null && _coupon!.code == coupon.code) {
      return const CouponResult(false, 'This coupon is already applied');
    }
    final error = PricingService.couponError(coupon, _checkoutItems);
    if (error != null) {
      final generic =
          coupon.minSubtotalP > 0 &&
          coupon.eligibleCategory == null &&
          error.startsWith('Add items');
      return CouponResult(
        false,
        generic ? 'This coupon is not applicable to your order' : error,
      );
    }
    _coupon = coupon;
    notifyListeners();
    return CouponResult(true, '${coupon.code} applied successfully');
  }

  void removeCoupon() {
    _coupon = null;
    notifyListeners();
  }

  // ---- Order placement guard ---------------------------------------------

  /// Marks placement in progress. Returns false if already placing (prevents
  /// duplicate submissions from double taps).
  bool beginPlacing() {
    if (_isPlacing) return false;
    _isPlacing = true;
    notifyListeners();
    return true;
  }

  void endPlacing() {
    _isPlacing = false;
    notifyListeners();
  }

  /// Line ids currently in checkout (to clear from the cart after placing).
  List<String> get checkoutLineIds =>
      _checkoutItems.map((i) => i.lineId).toList();

  void reset() {
    _checkoutItems.clear();
    _combos = const [];
    _coupon = null;
    _useCoins = false;
    _currentStep = 0;
    _isPlacing = false;
    notifyListeners();
  }
}
