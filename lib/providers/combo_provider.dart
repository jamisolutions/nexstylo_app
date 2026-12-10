import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/combo_models.dart';

/// Combo offers (`GET combos`, `GET combos/:id`) and the combos in the bag
/// (`add-combo-to-cart`, `get-cart-combos`, `update-combo-cart-item`,
/// `delete-combo-cart-item`). The backend is the only source: no demo mode.
class ComboProvider extends ChangeNotifier {
  ComboProvider({ApiClient? api}) : _api = api;
  final ApiClient? _api;
  ApiClient get _client => _api ?? ApiClient.instance;

  List<Combo> combos = [];
  bool loading = false;
  bool loaded = false;
  String? error;

  List<CartCombo> cart = [];

  /// Full detail per combo (adds size charts, which the app does not show).
  final Map<String, Combo> _detail = {};

  Future<void> loadCombos() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final res = await _client.get('combos');
      combos = [
        for (final e in res.list)
          if (e is Map) Combo.fromApi(Map<String, dynamic>.from(e)),
      ];
      loaded = true;
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Could not load combos.';
    }
    loading = false;
    notifyListeners();
  }

  /// `GET combos/:id`; null (and [error]) when it is no longer live.
  Future<Combo?> loadCombo(String id) async {
    try {
      final res = await _client.get('combos/$id');
      final data = res.map['data'];
      if (data is! Map) return null;
      final c = Combo.fromApi(Map<String, dynamic>.from(data));
      _detail[id] = c;
      return c;
    } on ApiException catch (e) {
      error = e.message;
      return null;
    }
  }

  Combo? comboById(String id) =>
      _detail[id] ?? combos.where((c) => c.id == id).firstOrNull;

  // ---- Bag ------------------------------------------------------------------

  int get cartCount => cart.fold(0, (a, c) => a + c.quantity);
  int get cartTotalP => cart.fold(0, (a, c) => a + c.linePriceP);
  int get cartListTotalP => cart.fold(0, (a, c) => a + c.lineListP);
  bool get cartHasProblem => cart.any((c) => c.problem != null);

  Future<void> loadCart() async {
    try {
      final res = await _client.get('get-cart-combos');
      cart = [
        for (final e in res.list)
          if (e is Map) CartCombo.fromApi(Map<String, dynamic>.from(e)),
      ];
    } on ApiException {
      // Keep the previous list.
    }
    notifyListeners();
  }

  void reset() {
    cart = [];
    notifyListeners();
  }

  /// Adds (or re-sizes) a combo. Returns the server message on failure.
  Future<String?> addToCart(Combo combo, List<ComboPick> picks) async {
    try {
      await _client.post(
        'add-combo-to-cart',
        body: {
          'comboId': combo.id,
          'sizes': [for (final p in picks) p.toApi()],
        },
      );
    } on ApiException catch (e) {
      return e.message;
    }
    await loadCart();
    return null;
  }

  Future<String?> setQuantity(CartCombo line, int quantity) async {
    if (quantity < 1) return remove(line);
    try {
      await _client.post(
        'update-combo-cart-item',
        body: {'id': line.id, 'quantity': quantity},
      );
    } on ApiException catch (e) {
      await loadCart();
      return e.message;
    }
    await loadCart();
    return null;
  }

  Future<String?> remove(CartCombo line) async {
    try {
      await _client.post('delete-combo-cart-item', body: {'id': line.id});
    } on ApiException catch (e) {
      await loadCart();
      return e.message;
    }
    cart = cart.where((c) => c.id != line.id).toList();
    notifyListeners();
    return null;
  }

  /// `make-payment` `combos` body.
  List<Map<String, dynamic>> checkoutBody() => [
    for (final c in cart)
      {
        'comboId': c.combo.id,
        'quantity': c.quantity,
        'sizes': [for (final p in c.picks) p.toApi()],
      },
  ];
}
