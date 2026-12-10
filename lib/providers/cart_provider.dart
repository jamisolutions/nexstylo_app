import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/api/media_dtos.dart';
import '../models/api/product_mapper.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/mock_coupons.dart';
import '../data/mock_products.dart';
import '../models/cart_item_model.dart';
import '../models/checkout_model.dart';
import '../models/coupon_model.dart';
import '../models/product_model.dart';

/// Result of attempting to apply a coupon.
class CouponResult {
  final bool success;
  final String message;
  const CouponResult(this.success, this.message);
}

/// Shared shopping cart. Each unique (product, colour, size) is a line item.
///
/// In [remote] mode the cart lives on the server (`get-cart-items`,
/// `add-to-cart`, `update-cart-item`, `delete-cart-item`): one row per
/// product with a single size and a quantity, no colour. Local state is
/// updated optimistically and rolled back from the server on failure.
class CartProvider extends ChangeNotifier {
  CartProvider({this.remote = false, ApiClient? api}) : _api = api;

  final bool remote;
  final ApiClient? _api;
  ApiClient get _client => _api ?? ApiClient.instance;

  /// Message of the last failed server call (cleared on success).
  String? lastError;
  bool isLoading = false;

  static const _prefsKey = 'nexstylo_cart_v1';
  static const int maxQtyPerItem = 10;

  final List<CartItem> _items = [];
  Coupon? _coupon;

  /// Whether the shopper qualifies as a first-time buyer (drives NEXNEW).
  bool isFirstOrder = true;

  List<CartItem> get items => List.unmodifiable(_items);
  Coupon? get appliedCoupon => _coupon;

  bool get isEmpty => _items.isEmpty;
  bool get isNotEmpty => _items.isNotEmpty;

  /// Total quantity across all line items — used by the bag badge.
  int get itemCount => _items.fold(0, (sum, i) => sum + i.quantity);

  int get lineCount => _items.length;

  /// The backend charges no shipping fee, so remote carts never add one.
  PriceBreakdown get breakdown => PricingService.calculate(
    _items,
    coupon: _coupon,
    isFirstOrder: isFirstOrder,
    chargeShipping: !remote,
  );

  CartItem? _find(String productId, String color, String size) {
    for (final i in _items) {
      if (i.product.id == productId && i.color == color && i.size == size) {
        return i;
      }
    }
    return null;
  }

  void add(Product product, String color, String size, {int quantity = 1}) {
    if (remote) {
      unawaited(addItem(product, color, size, quantity: quantity));
      return;
    }
    final existing = _find(product.id, color, size);
    if (existing != null) {
      existing.quantity = (existing.quantity + quantity).clamp(
        1,
        maxQtyPerItem,
      );
    } else {
      _items.add(
        CartItem(
          product: product,
          color: color,
          size: size,
          quantity: quantity.clamp(1, maxQtyPerItem),
        ),
      );
    }
    _revalidateCoupon();
    _persist();
    notifyListeners();
  }

  /// Adds to the cart and reports the outcome: null on success, otherwise a
  /// message to show the customer (remote failures, e.g. "Item already in
  /// cart" for another size is turned into a size change instead).
  Future<String?> addItem(
    Product product,
    String color,
    String size, {
    int quantity = 1,
  }) async {
    if (!remote) {
      add(product, color, size, quantity: quantity);
      return null;
    }
    try {
      CartItem? existing;
      for (final i in _items) {
        if (i.product.id == product.id) existing = i;
      }
      if (existing == null) {
        final res = await _client.post(
          'add-to-cart',
          body: {'product_id': product.id, 'size': size},
        );
        final id = res.map['_id'];
        if (quantity > 1 && id != null) {
          await _client.post(
            'update-cart-item',
            body: {'id': '$id', 'size': size, 'quantity': quantity},
          );
        }
      } else {
        // The backend keeps one row per product: adding it again changes
        // the size and adds to the quantity.
        final sameSize = existing.size == size;
        final qty = (sameSize ? existing.quantity + quantity : quantity).clamp(
          1,
          maxQtyPerItem,
        );
        await _client.post(
          'update-cart-item',
          body: {'id': existing.serverId, 'size': size, 'quantity': qty},
        );
      }
      lastError = null;
      await loadFromServer();
      return null;
    } on ApiException catch (e) {
      lastError = e.message;
      notifyListeners();
      return e.message;
    }
  }

  /// Replaces the local cart with the server's (`GET get-cart-items`).
  Future<void> loadFromServer() async {
    if (!remote) return;
    isLoading = true;
    notifyListeners();
    try {
      final res = await _client.get('get-cart-items');
      _items
        ..clear()
        ..addAll([
          for (final row in res.list)
            if (row is Map) ?_itemFromRow(Map<String, dynamic>.from(row)),
        ]);
      _revalidateCoupon();
      lastError = null;
    } on ApiException catch (e) {
      lastError = e.message;
    } finally {
      isLoading = false;
      notifyListeners();
    }
    await _refreshCoupon();
  }

  CartItem? _itemFromRow(Map<String, dynamic> row) {
    final sku = '${row['product_id'] ?? ''}';
    if (sku.isEmpty) return null;
    // `_id` of a cart row is the cart-line id; the product's own id is
    // `mongo_id`, which the app calls dbId.
    final product = productFromApi(
      ApiProductSummary.fromJson({...row, '_id': row['mongo_id']}),
      categories: {
        if ('${row['category_name'] ?? ''}'.isNotEmpty)
          '${row['category_name']}',
      },
    );
    final sizes = <String, int>{
      for (final e in (row['sizes'] is List ? row['sizes'] as List : const []))
        if (e is Map) '${e['size']}': (e['stock'] as num?)?.toInt() ?? 0,
    };
    final qty = (row['quantity'] as num?)?.toInt() ?? 1;
    return CartItem(
      product: product,
      color: '',
      size: '${row['size'] ?? ''}',
      quantity: qty.clamp(1, maxQtyPerItem),
      serverId: '${row['_id']}',
      stock: (row['stock'] as num?)?.toInt(),
      sizeStock: sizes,
    );
  }

  /// Signed out: forget the (server-owned) cart without touching the server.
  void reset() {
    _items.clear();
    _coupon = null;
    lastError = null;
    notifyListeners();
  }

  /// Pushes a quantity/size change; on failure restores the server's cart.
  Future<void> _syncLine(CartItem item) async {
    try {
      await _client.post(
        'update-cart-item',
        body: {
          'id': item.serverId,
          'size': item.size,
          'quantity': item.quantity,
        },
      );
      lastError = null;
    } on ApiException catch (e) {
      lastError = e.message;
      await loadFromServer();
    }
  }

  void increment(String lineId) {
    final item = _byLine(lineId);
    final limit = remote && item?.stock != null
        ? (item!.stock! < maxQtyPerItem ? item.stock! : maxQtyPerItem)
        : maxQtyPerItem;
    if (item != null && item.quantity < limit) {
      item.quantity++;
      if (remote) unawaited(_syncLine(item));
      _revalidateCoupon();
      _persist();
      notifyListeners();
    }
  }

  void decrement(String lineId) {
    final item = _byLine(lineId);
    if (item != null && item.quantity > 1) {
      item.quantity--;
      if (remote) unawaited(_syncLine(item));
      _revalidateCoupon();
      _persist();
      notifyListeners();
    }
  }

  void remove(String lineId) {
    if (remote) {
      final item = _byLine(lineId);
      if (item?.serverId != null) unawaited(_deleteOnServer([item!.serverId!]));
    }
    _items.removeWhere((i) => i.lineId == lineId);
    _revalidateCoupon();
    _persist();
    notifyListeners();
  }

  /// Removes the given line items (used after an order is placed).
  void removeLines(Iterable<String> lineIds) {
    final set = lineIds.toSet();
    _items.removeWhere((i) => set.contains(i.lineId));
    _revalidateCoupon();
    _persist();
    notifyListeners();
  }

  Future<void> _deleteOnServer(List<String> ids) async {
    try {
      for (final id in ids) {
        await _client.post('delete-cart-item', body: {'id': id});
      }
      lastError = null;
    } on ApiException catch (e) {
      lastError = e.message;
      await loadFromServer();
    }
  }

  void clear() {
    if (remote) {
      unawaited(
        _deleteOnServer([
          for (final i in _items)
            if (i.serverId != null) i.serverId!,
        ]),
      );
    }
    _items.clear();
    _coupon = null;
    _persist();
    notifyListeners();
  }

  CartItem? _byLine(String lineId) {
    for (final i in _items) {
      if (i.lineId == lineId) return i;
    }
    return null;
  }

  // ---- Coupons ------------------------------------------------------------

  CouponResult applyCoupon(String code) {
    final coupon = findCoupon(code);
    if (coupon == null) {
      return const CouponResult(false, 'Invalid coupon code');
    }
    if (_coupon != null && _coupon!.code == coupon.code) {
      return const CouponResult(false, 'This coupon is already applied');
    }
    final error = PricingService.couponError(
      coupon,
      _items,
      isFirstOrder: isFirstOrder,
    );
    if (error != null) return CouponResult(false, error);
    _coupon = coupon;
    _persist();
    notifyListeners();
    return CouponResult(true, '${coupon.code} applied successfully');
  }

  /// Applies [code]: validated by the backend (`POST check-coupon`) in
  /// remote mode, by the local demo rules otherwise.
  Future<CouponResult> applyCouponAsync(String code) async {
    if (!remote) return applyCoupon(code);
    final upper = code.trim().toUpperCase();
    if (upper.isEmpty) return const CouponResult(false, 'Enter a coupon code');
    if (_coupon?.code == upper) {
      return const CouponResult(false, 'This coupon is already applied');
    }
    if (_items.isEmpty) {
      return const CouponResult(false, 'Add items to your bag first');
    }
    try {
      final res = await _client.post(
        'check-coupon',
        body: {
          'couponCode': upper,
          'product_ids': [for (final i in _items) i.product.id],
        },
      );
      final body = res.map;
      // 200 with success:false = valid code, but not for this customer/cart.
      if (body['success'] != true) {
        return CouponResult(
          false,
          '${body['message'] ?? 'This coupon is not applicable'}',
        );
      }
      final data = body['data'];
      final c = data is Map ? data['coupon'] : null;
      if (c is! Map) {
        return const CouponResult(false, 'This coupon is not applicable');
      }
      final eligible = [
        for (final e
            in (data['eligibleProductIds'] is List
                ? data['eligibleProductIds'] as List
                : const []))
          '$e',
      ];
      final coupon = Coupon.fromApi(
        Map<String, dynamic>.from(c),
        eligible: eligible.isEmpty ? null : eligible,
      );
      final error = PricingService.couponError(coupon, _items);
      if (error != null) return CouponResult(false, error);
      _coupon = coupon;
      notifyListeners();
      return CouponResult(true, '${coupon.code} applied successfully');
    } on ApiException catch (e) {
      return CouponResult(false, e.message);
    }
  }

  /// Re-checks the applied coupon after the cart changed (a new product may
  /// or may not be covered by it). Drops it when the server now rejects it.
  Future<void> _refreshCoupon() async {
    final current = _coupon;
    if (!remote || current == null || !current.fromServer) return;
    final code = current.code;
    _coupon = null;
    final r = await applyCouponAsync(code);
    if (!r.success && _coupon == null) {
      lastError = r.message;
    }
    notifyListeners();
  }

  void removeCoupon() {
    if (_coupon == null) return;
    _coupon = null;
    _persist();
    notifyListeners();
  }

  /// Drops the coupon if the cart no longer meets its rules.
  void _revalidateCoupon() {
    if (_coupon == null) return;
    if (PricingService.couponError(
          _coupon!,
          _items,
          isFirstOrder: isFirstOrder,
        ) !=
        null) {
      _coupon = null;
    }
  }

  // ---- Test fixture -------------------------------------------------------

  /// Loads the three-item cart shown in the reference design (for demos/tests).
  void loadTestFixture() {
    _items
      ..clear()
      ..add(
        CartItem(
          product: productById('p_linen_shirt')!,
          color: 'Beige',
          size: 'M',
        ),
      )
      ..add(
        CartItem(
          product: productById('p_cotton_shirt')!,
          color: 'Olive Green',
          size: 'L',
        ),
      )
      ..add(
        CartItem(
          product: productById('p_regular_trousers')!,
          color: 'Black',
          size: '32',
        ),
      );
    _coupon = null;
    _persist();
    notifyListeners();
  }

  // ---- Persistence --------------------------------------------------------

  Future<void> load() async {
    if (remote) return; // the server owns the cart
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final lines = (data['items'] as List?) ?? [];
      _items.clear();
      for (final l in lines) {
        final m = l as Map<String, dynamic>;
        final product = productById(m['productId'] as String);
        if (product == null) continue;
        _items.add(
          CartItem(
            product: product,
            color: m['color'] as String,
            size: m['size'] as String,
            quantity: (m['quantity'] as int).clamp(1, maxQtyPerItem),
          ),
        );
      }
      final couponCode = data['coupon'] as String?;
      if (couponCode != null) _coupon = findCoupon(couponCode);
      _revalidateCoupon();
      notifyListeners();
    } catch (_) {
      // Corrupt payload — ignore and start with an empty cart.
    }
  }

  Future<void> _persist() async {
    if (remote) return;
    final prefs = await SharedPreferences.getInstance();
    final data = {
      'items': _items.map((i) => i.toJson()).toList(),
      'coupon': _coupon?.code,
    };
    await prefs.setString(_prefsKey, jsonEncode(data));
  }
}
