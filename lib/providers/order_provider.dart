import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/mock_orders.dart';
import '../models/address_model.dart';
import '../models/cart_item_model.dart';
import '../models/checkout_model.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/order_model.dart';
import '../models/tracking_model.dart';
import '../services/payment_service.dart';

enum OrderFilter { all, active, delivered, cancelled }

extension OrderFilterX on OrderFilter {
  String get label {
    switch (this) {
      case OrderFilter.all:
        return 'All';
      case OrderFilter.active:
        return 'Active';
      case OrderFilter.delivered:
        return 'Delivered';
      case OrderFilter.cancelled:
        return 'Cancelled';
    }
  }
}

/// Owns order history: the mock seed orders plus any locally placed orders.
/// Placed orders are persisted; the seed orders are always present.
class OrderProvider extends ChangeNotifier {
  static const _prefsKey = 'nexstylo_orders_v1';
  static const _addressPrefsKey = 'nexstylo_order_address_edits_v1';
  static const _overridesPrefsKey = 'nexstylo_order_overrides_v1';

  /// Cancellations / payment updates applied to seed orders (placed orders
  /// are updated in place). Keyed by order id.
  final Map<String, Order> _overrides = {};

  /// Orders with a payment attempt in progress (blocks duplicate charges).
  final Set<String> _paying = {};
  bool isPaying(String orderId) => _paying.contains(orderId);

  /// Orders with a cancellation in progress (blocks duplicate cancels).
  final Set<String> _cancelling = {};

  /// Delivery-address edits made to seed orders (placed orders are edited in
  /// place). Keyed by order id.
  final Map<String, Address> _addressEdits = {};

  /// Remote mode: orders come from `get-user-orders`; no demo history.
  final bool remote;
  final ApiClient _api;
  List<Order> _server = [];
  bool _loading = false;
  String? _error;
  bool _loaded = false;

  OrderProvider({this.remote = false, ApiClient? api})
    : _api = api ?? ApiClient.instance;

  bool get loading => _loading;
  String? get error => _error;
  bool get loaded => _loaded;

  /// `GET get-user-orders` — the whole history (the backend does not
  /// paginate this route). Keeps the previous list on failure.
  Future<void> loadFromServer() async {
    if (!remote) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _api.get('get-user-orders');
      _server = [
        for (final e in res.list)
          if (e is Map) Order.fromApi(Map<String, dynamic>.from(e)),
      ]..sort((a, b) => b.placedAt.compareTo(a.placedAt));
      _loaded = true;
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Could not load your orders.';
    }
    _loading = false;
    notifyListeners();
  }

  /// Forgets the signed-in user's orders (sign-out).
  void resetAccount() {
    _server = [];
    _loaded = false;
    _error = null;
    notifyListeners();
  }

  /// `POST track-shipment {waybill}` -> Delhivery scans. Falls back to the
  /// order's own status when the order has no shipment yet or the courier
  /// call fails.
  Future<OrderTracking> trackOrder(Order order) async {
    if (!remote || !order.hasShipment) return orderTrackingFromOrder(order);
    try {
      final res = await _api.post(
        'track-shipment',
        body: {'waybill': order.awb},
      );
      return orderTrackingFromApi(order, res.map) ??
          orderTrackingFromOrder(order);
    } on ApiException {
      return orderTrackingFromOrder(order);
    }
  }

  final List<Order> _placed = []; // user-placed (persisted), newest first
  OrderFilter _filter = OrderFilter.all;
  String _search = '';

  OrderFilter get filter => _filter;
  String get search => _search;

  /// All orders, newest first (placed orders precede the seed history).
  List<Order> get orders {
    if (remote) return _server;
    final all = [
      ..._placed,
      ...kMockOrders.map((o) {
        final base = _overrides[o.id] ?? o;
        return _addressEdits.containsKey(o.id)
            ? base.copyWith(address: _addressEdits[o.id])
            : base;
      }),
    ];
    all.sort((a, b) => b.placedAt.compareTo(a.placedAt));
    return all;
  }

  int countFor(OrderFilter f) {
    switch (f) {
      case OrderFilter.all:
        return orders.length;
      case OrderFilter.active:
        return orders.where((o) => o.status.isActive).length;
      case OrderFilter.delivered:
        return orders.where((o) => o.status == OrderStatus.delivered).length;
      case OrderFilter.cancelled:
        return orders.where((o) => o.status == OrderStatus.cancelled).length;
    }
  }

  List<Order> get visibleOrders {
    Iterable<Order> list = orders;
    switch (_filter) {
      case OrderFilter.all:
        break;
      case OrderFilter.active:
        list = list.where((o) => o.status.isActive);
        break;
      case OrderFilter.delivered:
        list = list.where((o) => o.status == OrderStatus.delivered);
        break;
      case OrderFilter.cancelled:
        list = list.where((o) => o.status == OrderStatus.cancelled);
        break;
    }
    final q = _search.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where(
        (o) =>
            o.id.toLowerCase().contains(q) ||
            o.items.any(
              (i) =>
                  i.name.toLowerCase().contains(q) ||
                  i.subtitle.toLowerCase().contains(q) ||
                  'nexstylo'.contains(q),
            ),
      );
    }
    return list.toList();
  }

  void setFilter(OrderFilter f) {
    _filter = f;
    notifyListeners();
  }

  void setSearch(String value) {
    _search = value;
    notifyListeners();
  }

  Order? byId(String id) {
    for (final o in orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  /// Places a simulated order from the given checkout data, persists it and
  /// returns the created order. Newest orders appear first in history.
  Future<Order> placeOrder({
    required List<CartItem> items,
    required Address address,
    required String paymentLabel,
    required PriceBreakdown price,
    PaymentStatus? paymentStatus,
    String? paymentFailureReason,
    String? couponCode,
  }) async {
    final now = DateTime.now();
    final order = Order(
      id: _generateId(now),
      placedAt: now,
      status: OrderStatus.confirmed,
      items: items.map(OrderItem.fromCartItem).toList(),
      address: address,
      paymentLabel: paymentLabel,
      price: price,
      paymentStatus: paymentStatus,
      paymentAttemptAt: paymentStatus == PaymentStatus.failed ? now : null,
      paymentFailureReason: paymentFailureReason,
      couponCode: couponCode,
    );
    _placed.insert(0, order);
    notifyListeners();
    await _persist();
    return order;
  }

  /// Updates the delivery address of an order that has not shipped yet.
  /// Returns false when the order's status no longer allows edits.
  Future<bool> updateOrderAddress(String orderId, Address address) async {
    final order = byId(orderId);
    if (order == null || !order.status.canEditAddress) return false;
    final idx = _placed.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      _placed[idx] = _placed[idx].copyWith(address: address);
      notifyListeners();
      await _persist();
    } else {
      _addressEdits[orderId] = address;
      notifyListeners();
      await _persistAddressEdits();
    }
    return true;
  }

  /// Applies [change] to an order (placed orders in place, seed orders via
  /// an override) and persists it.
  Future<Order?> _update(String orderId, Order Function(Order) change) async {
    final idx = _placed.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      _placed[idx] = change(_placed[idx]);
      notifyListeners();
      await _persist();
      return _placed[idx];
    }
    final current = byId(orderId);
    if (current == null) return null;
    final updated = change(current);
    _overrides[orderId] = updated;
    notifyListeners();
    await _persistOverrides();
    return updated;
  }

  /// Cancels an order that has not gone out for delivery yet, saving the
  /// reason, note and timestamp. Returns null (and changes nothing) when the
  /// order cannot be cancelled — e.g. it was already cancelled.
  ///
  /// A refund is only initiated when the order was actually paid.
  Future<Order?> cancelOrder(
    String orderId, {
    required String reason,
    String note = '',
    DateTime? now,
  }) async {
    final order = byId(orderId);
    if (order == null || !order.canCancel || _cancelling.contains(orderId)) {
      return null;
    }
    _cancelling.add(orderId);
    try {
      if (remote) return await _cancelOnServer(order, reason, note);
      return await _update(
        orderId,
        (o) => o.copyWith(
          status: OrderStatus.cancelled,
          cancelledAt: now ?? DateTime.now(),
          cancelReason: reason,
          cancelNote: note.trim(),
          refundStatus: o.isPaid ? 'Refund Initiated' : null,
        ),
      );
    } finally {
      _cancelling.remove(orderId);
    }
  }

  /// Message of the last refused cancellation (for a SnackBar).
  String? cancelError;

  Future<Order?> _cancelOnServer(
    Order order,
    String reason,
    String note,
  ) async {
    cancelError = null;
    try {
      await _api.post('cancel-shipment', body: {'orderId': order.dbId});
    } on ApiException catch (e) {
      cancelError = e.message;
      await loadFromServer();
      return null;
    }
    await loadFromServer();
    return byId(order.id);
  }

  /// Retries the payment of an order whose payment failed (simulated via
  /// [PaymentService]). [beforeCharge] runs once the attempt is accepted and
  /// may veto it with a failure reason (e.g. insufficient wallet balance).
  ///
  /// Never marks a failed attempt as paid; a second call while one is
  /// running, or for an order that is already paid / cancelled, is refused.
  Future<PaymentResult> retryPayment(
    String orderId, {
    required PaymentMethod method,
    Future<String?> Function(Order order)? beforeCharge,
  }) async {
    final order = byId(orderId);
    if (order == null) {
      return const PaymentResult.failure('Order not found.');
    }
    if (order.isPaid) {
      return const PaymentResult.failure('This order is already paid.');
    }
    if (order.status == OrderStatus.cancelled) {
      return const PaymentResult.failure('This order was cancelled.');
    }
    if (_paying.contains(orderId)) {
      return const PaymentResult.failure('A payment is already in progress.');
    }
    _paying.add(orderId);
    notifyListeners();
    try {
      final veto = await beforeCharge?.call(order);
      final result = veto != null
          ? PaymentResult.failure(veto)
          : await PaymentService.charge(
              method: method,
              amountP: order.price.totalPayableP,
            );
      await _update(
        orderId,
        (o) => result.success
            ? o.copyWith(
                paymentStatus: PaymentStatus.paid,
                paymentLabel: method.orderLabel,
              )
            : o.copyWith(
                paymentStatus: PaymentStatus.failed,
                paymentLabel: method.orderLabel,
                paymentAttemptAt: DateTime.now(),
                paymentFailureReason: result.failureReason,
              ),
      );
      return result;
    } finally {
      _paying.remove(orderId);
      notifyListeners();
    }
  }

  String _generateId(DateTime now) {
    final datePart = DateFormat('yyyyMMdd').format(now);
    final seq = (now.millisecondsSinceEpoch % 10000).toString().padLeft(4, '0');
    return 'NEX$datePart$seq';
  }

  // ---- Persistence --------------------------------------------------------

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final edits = prefs.getString(_addressPrefsKey);
    if (edits != null) {
      try {
        final map = jsonDecode(edits) as Map<String, dynamic>;
        _addressEdits
          ..clear()
          ..addAll(
            map.map(
              (k, v) =>
                  MapEntry(k, Address.fromJson(v as Map<String, dynamic>)),
            ),
          );
      } catch (_) {
        // Ignore corrupt edits.
      }
    }
    final overrides = prefs.getString(_overridesPrefsKey);
    if (overrides != null) {
      try {
        final map = jsonDecode(overrides) as Map<String, dynamic>;
        _overrides
          ..clear()
          ..addAll(
            map.map(
              (k, v) => MapEntry(k, Order.fromJson(v as Map<String, dynamic>)),
            ),
          );
      } catch (_) {
        // Ignore corrupt overrides.
      }
    }
    final raw = prefs.getString(_prefsKey);
    if (raw == null) {
      if (_addressEdits.isNotEmpty || _overrides.isNotEmpty) {
        notifyListeners();
      }
      return;
    }
    try {
      final list = jsonDecode(raw) as List;
      _placed
        ..clear()
        ..addAll(list.map((e) => Order.fromJson(e as Map<String, dynamic>)));
      notifyListeners();
    } catch (_) {
      // Ignore corrupt history.
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(_placed.map((o) => o.toJson()).toList());
    await prefs.setString(_prefsKey, raw);
  }

  Future<void> _persistOverrides() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _overridesPrefsKey,
      jsonEncode(_overrides.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  Future<void> _persistAddressEdits() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _addressPrefsKey,
      jsonEncode(_addressEdits.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }
}
