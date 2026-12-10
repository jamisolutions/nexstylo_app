import 'product_model.dart';

/// A line item in the cart. Each unique (product, color, size) is a separate
/// line item, so changing size/colour never merges two different selections.
class CartItem {
  final Product product;
  final String color;
  final String size;
  int quantity;

  /// Backend cart row id (`_id` of `get-cart-items`); null for local items.
  final String? serverId;

  /// Units available in the chosen [size] (backend `stock`); null = unknown.
  final int? stock;

  /// Every size the product comes in, with its stock (backend `sizes[]`).
  final Map<String, int> sizeStock;

  CartItem({
    required this.product,
    required this.color,
    required this.size,
    this.quantity = 1,
    this.serverId,
    this.stock,
    this.sizeStock = const {},
  });

  /// Stable identity used for de-duplication and persistence.
  String get lineId => '${product.id}|$color|$size';

  int get unitPriceP => product.priceP;
  int get unitMrpP => product.mrpP;

  int get lineTotalP => unitPriceP * quantity;
  int get lineMrpTotalP => unitMrpP * quantity;

  Map<String, dynamic> toJson() => {
    'productId': product.id,
    'color': color,
    'size': size,
    'quantity': quantity,
  };
}
