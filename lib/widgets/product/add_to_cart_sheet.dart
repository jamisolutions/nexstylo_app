import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../models/product_model.dart';
import '../../providers/cart_provider.dart';
import '../common/price_widget.dart';
import '../common/primary_button.dart';
import '../common/product_image.dart';
import 'color_selector.dart';
import 'size_selector.dart';

/// Adds [product] to the shared cart. Products with a choice of colour or
/// size open a variant sheet first; single-variant products are added
/// directly. Confirms with a SnackBar linking to the bag.
Future<void> addToCartWithVariants(
  BuildContext context,
  Product product,
) async {
  final needsChoice = product.colors.length > 1 || product.sizes.length > 1;
  if (!needsChoice) {
    final color = product.colors.isEmpty
        ? 'Default'
        : product.colors.first.name;
    final size = product.sizes.isEmpty ? 'One Size' : product.sizes.first;
    final error = await context.read<CartProvider>().addItem(
      product,
      color,
      size,
    );
    if (!context.mounted) return;
    _confirm(context, product.name, color, size, error: error);
    return;
  }
  final choice = await showModalBottomSheet<(String, String)>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _VariantSheet(product: product),
  );
  if (choice == null || !context.mounted) return;
  final error = await context.read<CartProvider>().addItem(
    product,
    choice.$1,
    choice.$2,
  );
  if (!context.mounted) return;
  _confirm(context, product.name, choice.$1, choice.$2, error: error);
}

void _confirm(
  BuildContext context,
  String name,
  String color,
  String size, {
  String? error,
}) {
  if (error != null) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error)));
    return;
  }
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('$name ($color, $size) added to bag'),
        action: SnackBarAction(
          label: 'VIEW BAG',
          textColor: AppColors.white,
          onPressed: () => Navigator.pushNamed(context, AppRoutes.cart),
        ),
      ),
    );
}

class _VariantSheet extends StatefulWidget {
  final Product product;
  const _VariantSheet({required this.product});

  @override
  State<_VariantSheet> createState() => _VariantSheetState();
}

class _VariantSheetState extends State<_VariantSheet> {
  late String _color = widget.product.colors.isEmpty
      ? 'Default'
      : widget.product.colors.first.name;
  late String _size = widget.product.sizes.length == 1
      ? widget.product.sizes.first
      : '';
  String? _error;

  Set<String> get _disabled => widget.product.sizes
      .where((s) => !widget.product.isVariantAvailable(_color, s))
      .toSet();

  void _add() {
    if (_size.isEmpty) {
      setState(() => _error = 'Please select a size');
      return;
    }
    Navigator.pop(context, (_color, _size));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.lg,
          12,
          AppSizes.lg,
          AppSizes.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 64,
                    height: 72,
                    child: ProductImage(assetPath: p.images.first),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      PriceWidget(priceP: p.priceP, mrpP: p.mrpP),
                    ],
                  ),
                ),
              ],
            ),
            if (p.colors.length > 1) ...[
              const SizedBox(height: 18),
              Text(
                'Color: $_color',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              ColorSelector(
                colors: p.colors,
                selected: _color,
                onSelected: (c) => setState(() {
                  _color = c;
                  if (_disabled.contains(_size)) _size = '';
                }),
              ),
            ],
            if (p.sizes.length > 1) ...[
              const SizedBox(height: 18),
              const Text(
                'Select Size',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              SizeSelector(
                sizes: p.sizes,
                selected: _size,
                disabled: _disabled,
                onSelected: (s) => setState(() {
                  _size = s;
                  _error = null;
                }),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  color: AppColors.discountRed,
                  fontSize: 13,
                ),
              ),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Add to Bag',
              leadingIcon: Icons.shopping_bag_outlined,
              onPressed: _add,
            ),
          ],
        ),
      ),
    );
  }
}
