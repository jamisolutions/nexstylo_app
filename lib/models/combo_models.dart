import '../core/utils/currency_formatter.dart';

int _paise(dynamic v) => v is num ? (v * 100).round() : 0;
String _s(dynamic v) => v == null ? '' : '$v'.trim();

/// One product inside a combo, bought [quantity] times (one size per unit).
class ComboItem {
  final String productId; // Mongo _id
  final String sku;
  final String name;
  final String image;
  final int quantity;
  final int priceP;

  /// In-stock sizes (`stock` > 0) with their stock.
  final Map<String, int> sizes;

  const ComboItem({
    required this.productId,
    required this.sku,
    required this.name,
    required this.image,
    required this.quantity,
    required this.priceP,
    required this.sizes,
  });

  factory ComboItem.fromApi(Map<String, dynamic> j) {
    final sizes = <String, int>{};
    for (final e in (j['sizes'] is List ? j['sizes'] as List : const [])) {
      if (e is Map && e['size'] != null) {
        final stock = e['stock'] is num ? (e['stock'] as num).toInt() : 0;
        if (stock > 0) sizes['${e['size']}'] = stock;
      }
    }
    return ComboItem(
      productId: _s(j['product_id']),
      sku: _s(j['sku']),
      name: _s(j['name']),
      image: _s(j['mainimage']),
      quantity: j['quantity'] is num ? (j['quantity'] as num).toInt() : 1,
      priceP: _paise(j['sale_price'] ?? j['regular_price']),
      sizes: sizes,
    );
  }
}

/// A live combo offer (`GET combos`, `GET combos/:id`).
class Combo {
  final String id;
  final String name;
  final String description;
  final String discountType; // FixedPrice | Percentage | Flat | OnePlusOne
  final String image;
  final List<String> images;
  final int listTotalP;
  final int priceP;
  final int savingP;
  final DateTime? endsAt;
  final bool inStock;
  final String status;
  final List<ComboItem> items;

  const Combo({
    required this.id,
    required this.name,
    required this.description,
    required this.discountType,
    required this.image,
    required this.images,
    required this.listTotalP,
    required this.priceP,
    required this.savingP,
    required this.endsAt,
    required this.inStock,
    required this.status,
    required this.items,
  });

  /// Units the customer must pick a size for.
  int get unitCount => items.fold(0, (a, i) => a + i.quantity);

  bool get isLive => status == 'live';

  String get offerLabel => switch (discountType) {
    'OnePlusOne' => 'Buy 1 Get 1',
    _ =>
      savingP > 0
          ? 'Save ${CurrencyFormatter.fromPaise(savingP)}'
          : 'Combo offer',
  };

  factory Combo.fromApi(Map<String, dynamic> j) => Combo(
    id: _s(j['_id']),
    name: _s(j['name']),
    description: _s(j['description']),
    discountType: _s(j['discountType']),
    image: _s(j['mainimage']),
    images: [
      for (final e in (j['images'] is List ? j['images'] as List : const []))
        if (_s(e).isNotEmpty) _s(e),
    ],
    listTotalP: _paise(j['listTotal']),
    priceP: _paise(j['price']),
    savingP: _paise(j['saving']),
    endsAt: DateTime.tryParse(_s(j['endDate']))?.toLocal(),
    inStock: j['inStock'] != false,
    status: _s(j['status']),
    items: [
      for (final e in (j['items'] is List ? j['items'] as List : const []))
        if (e is Map) ComboItem.fromApi(Map<String, dynamic>.from(e)),
    ],
  );
}

/// One size choice per unit: `{productId, size}`.
class ComboPick {
  final String productId;
  final String size;
  const ComboPick(this.productId, this.size);
  Map<String, String> toApi() => {'productId': productId, 'size': size};
}

/// A combo in the bag (`GET get-cart-combos`).
class CartCombo {
  final String id; // cart row _id
  final int quantity;
  final List<ComboPick> picks;
  final Combo combo;

  /// Why it can't be bought right now (stock / expired), else null.
  final String? problem;

  const CartCombo({
    required this.id,
    required this.quantity,
    required this.picks,
    required this.combo,
    this.problem,
  });

  int get linePriceP => combo.priceP * quantity;
  int get lineListP => combo.listTotalP * quantity;

  factory CartCombo.fromApi(Map<String, dynamic> j) {
    final p = j['problem'];
    return CartCombo(
      id: _s(j['_id']),
      quantity: j['quantity'] is num ? (j['quantity'] as num).toInt() : 1,
      picks: [
        for (final e in (j['sizes'] is List ? j['sizes'] as List : const []))
          if (e is Map) ComboPick(_s(e['productId']), _s(e['size'])),
      ],
      combo: Combo.fromApi(
        j['combo'] is Map
            ? Map<String, dynamic>.from(j['combo'] as Map)
            : const {},
      ),
      problem: p is String && p.isNotEmpty ? p : null,
    );
  }
}
