import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/routes/app_routes.dart';
import '../../../models/product_model.dart';
import '../../../providers/product_provider.dart';
import '../../../widgets/common/price_widget.dart';
import '../../../widgets/common/product_image.dart';

/// Bottom sheets + dialogs for the Shop screen (sort, filter, search).
class ShopSheets {
  ShopSheets._();

  static void wishlistInfo(BuildContext context) =>
      Navigator.pushNamed(context, AppRoutes.wishlist);

  static void sort(BuildContext context, ProductProvider provider) {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return _SheetWrapper(
          title: 'Sort By',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: SortOption.values.map((opt) {
              final selected = provider.sort == opt;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  opt.label,
                  style: TextStyle(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                trailing: selected
                    ? const Icon(
                        Icons.check_rounded,
                        color: AppColors.primaryBlack,
                      )
                    : null,
                onTap: () {
                  provider.setSort(opt);
                  Navigator.pop(context);
                },
              );
            }).toList(),
          ),
        );
      },
    );
  }

  static void filter(BuildContext context, ProductProvider provider) {
    PriceBucket bucket = provider.priceBucket;
    bool onlyDiscounted = provider.onlyDiscounted;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return _SheetWrapper(
              title: 'Filter',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Price Range',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: PriceBucket.values.map((b) {
                      final selected = bucket == b;
                      return GestureDetector(
                        onTap: () => setSheetState(() => bucket = b),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primaryBlack
                                : AppColors.lightGrey,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Text(
                            b.label,
                            style: TextStyle(
                              color: selected
                                  ? AppColors.white
                                  : AppColors.primaryText,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.primaryBlack,
                    title: const Text(
                      'Discounted items only',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    value: onlyDiscounted,
                    onChanged: (v) => setSheetState(() => onlyDiscounted = v),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            provider.clearFilters();
                            Navigator.pop(context);
                          },
                          child: const Text('Clear'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            provider.applyFilters(
                              priceBucket: bucket,
                              onlyDiscounted: onlyDiscounted,
                            );
                            Navigator.pop(context);
                          },
                          child: const Text('Apply'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// Lightweight product search dialog.
void showProductSearch(BuildContext context) {
  showDialog(context: context, builder: (_) => const _SearchDialog());
}

class _SearchDialog extends StatefulWidget {
  const _SearchDialog();

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ProductProvider>();
    final results = _query.trim().isEmpty
        ? <Product>[]
        : provider.all
              .where(
                (p) =>
                    p.name.toLowerCase().contains(_query.toLowerCase()) ||
                    p.subtitle.toLowerCase().contains(_query.toLowerCase()),
              )
              .take(6)
              .toList();

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 60),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search for products...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 12),
            if (_query.trim().isNotEmpty && results.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'No matching products',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
              ),
            ...results.map(
              (p) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 44,
                    height: 52,
                    child: ProductImage(assetPath: p.images.first),
                  ),
                ),
                title: Text(
                  p.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: PriceWidget(
                  priceP: p.priceP,
                  mrpP: p.mrpP,
                  priceSize: 13,
                ),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(
                    context,
                    AppRoutes.productDetails,
                    arguments: p,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetWrapper extends StatelessWidget {
  final String title;
  final Widget child;
  const _SheetWrapper({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSizes.lg, 12, AppSizes.lg, 20),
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
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
