import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../data/mock_products.dart';
import '../models/api/media_dtos.dart';
import '../models/api/product_mapper.dart';
import '../models/product_model.dart';

/// Shared wishlist state. Demo mode persists product ids locally; in
/// [remote] mode the wishlist is the backend's favourites
/// (`get-favourite-items`, and `add-to-favourite` which *toggles* by SKU).
class WishlistProvider extends ChangeNotifier {
  WishlistProvider({this.remote = false, ApiClient? api}) : _api = api;

  final bool remote;
  final ApiClient? _api;
  ApiClient get _client => _api ?? ApiClient.instance;

  /// Message of the last failed server call.
  String? lastError;

  /// Products of the server favourites, newest first (remote mode).
  List<Product> _remoteItems = [];

  static const _prefsKey = 'nexstylo_wishlist_v1';

  /// First-launch wishlist (the sample products on the Wishlist reference).
  static const List<String> defaultIds = [
    'p_solid_shirt',
    'p_pink_dress',
    'p_classic_sneakers',
    'p_sunglasses',
  ];

  final Set<String> _ids = {};

  Set<String> get ids => _ids;
  int get count => _ids.length;

  bool contains(String productId) => _ids.contains(productId);

  /// Most recently added first.
  List<Product> get items => remote
      ? List.unmodifiable(_remoteItems)
      : _ids.toList().reversed.map(productById).whereType<Product>().toList();

  /// Wishlist products matching a shop category ('All' = everything).
  List<Product> itemsIn(String category) => category == 'All'
      ? items
      : items.where((p) => p.categories.contains(category)).toList();

  /// Replaces the local state with the server's favourites.
  Future<void> loadFromServer() async {
    if (!remote) return;
    try {
      final res = await _client.get('get-favourite-items');
      _remoteItems = [
        for (final row in res.list)
          // `_id` is the favourite row, not the product, so it is dropped;
          // the product's own id is filled in when its detail loads.
          if (row is Map)
            productFromApi(
              ApiProductSummary.fromJson({
                ...Map<String, dynamic>.from(row),
                '_id': '',
              }),
            ),
      ];
      _ids
        ..clear()
        ..addAll(_remoteItems.map((p) => p.id));
      lastError = null;
    } on ApiException catch (e) {
      lastError = e.message;
    }
    notifyListeners();
  }

  /// Signed out: forget the server-owned list without calling the server.
  void reset() {
    _ids.clear();
    _remoteItems = [];
    lastError = null;
    notifyListeners();
  }

  /// `POST add-to-favourite {product_id: SKU}` toggles; on failure the
  /// optimistic change is undone by reloading.
  Future<void> _toggleOnServer(String sku) async {
    try {
      await _client.post('add-to-favourite', body: {'product_id': sku});
      lastError = null;
    } on ApiException catch (e) {
      lastError = e.message;
    }
    await loadFromServer();
  }

  Future<void> load() async {
    if (remote) return; // loadFromServer() runs once signed in
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_prefsKey);
    _ids
      ..clear()
      ..addAll(stored ?? defaultIds);
    notifyListeners();
  }

  void toggle(Product product) {
    if (remote) {
      if (!_ids.add(product.id)) {
        _ids.remove(product.id);
        _remoteItems = [
          for (final p in _remoteItems)
            if (p.id != product.id) p,
        ];
      } else {
        _remoteItems = [product, ..._remoteItems];
      }
      notifyListeners();
      unawaited(_toggleOnServer(product.id));
      return;
    }
    if (!_ids.add(product.id)) {
      _ids.remove(product.id);
    }
    _persist();
    notifyListeners();
  }

  void add(String productId) {
    if (remote) {
      if (_ids.add(productId)) {
        notifyListeners();
        unawaited(_toggleOnServer(productId));
      }
      return;
    }
    if (_ids.add(productId)) {
      _persist();
      notifyListeners();
    }
  }

  void remove(String productId) {
    if (remote) {
      if (_ids.remove(productId)) {
        _remoteItems = [
          for (final p in _remoteItems)
            if (p.id != productId) p,
        ];
        notifyListeners();
        unawaited(_toggleOnServer(productId));
      }
      return;
    }
    if (_ids.remove(productId)) {
      _persist();
      notifyListeners();
    }
  }

  Future<void> _persist() async {
    if (remote) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefsKey, _ids.toList());
  }
}
