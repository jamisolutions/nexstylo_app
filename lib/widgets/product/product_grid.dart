import 'package:flutter/material.dart';
import '../../models/product_model.dart';
import 'product_card.dart';

/// A two-column responsive product grid. Can be embedded inside another
/// scroll view via [shrinkWrap] + [physics].
class ProductGrid extends StatelessWidget {
  final List<Product> products;
  final bool shrinkWrap;
  final ScrollPhysics? physics;
  final EdgeInsetsGeometry padding;

  const ProductGrid({
    super.key,
    required this.products,
    this.shrinkWrap = false,
    this.physics,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: padding,
      shrinkWrap: shrinkWrap,
      physics: physics,
      itemCount: products.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 18,
        childAspectRatio: productCardAspectRatio(context),
      ),
      itemBuilder: (context, index) => ProductCard(product: products[index]),
    );
  }
}
