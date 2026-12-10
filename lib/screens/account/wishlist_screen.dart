import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_nav.dart';
import '../../models/product_model.dart';
import '../../providers/wishlist_provider.dart';
import '../../widgets/common/count_chip_row.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/product/shoppable_product_card.dart';

/// Phase 3 · Screen 3 — My Wishlist (11.png, top row, panel 3). Uses the
/// shared [WishlistProvider], so hearts stay in sync with Shop and Product
/// Details.
class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  static const _filters = ['All', 'Men', 'Women'];
  String _filter = 'All';

  void _remove(Product p) {
    final wishlist = context.read<WishlistProvider>();
    wishlist.remove(p.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${p.name} removed from wishlist'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () => wishlist.add(p.id),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final wishlist = context.watch<WishlistProvider>();
    final items = wishlist.itemsIn(_filter);

    return NexstyloPageScaffold(
      header: HeaderIcons.bag,
      tab: NavTab.wishlist,
      body: wishlist.count == 0
          ? EmptyStateWidget(
              icon: Icons.favorite_border_rounded,
              title: 'Your wishlist is empty',
              message: 'Tap the heart on any product to save it here.',
              actionLabel: 'Continue Shopping',
              onAction: () => AppNav.home(context),
            )
          : Column(
              children: [
                const SizedBox(height: 14),
                CountChipRow<String>(
                  chips: [
                    for (final f in _filters)
                      CountChip(f, f, wishlist.itemsIn(f).length),
                  ],
                  selected: _filter,
                  onSelected: (f) => setState(() => _filter = f),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: items.isEmpty
                      ? EmptyStateWidget(
                          icon: Icons.filter_alt_off_outlined,
                          title: 'Nothing in $_filter',
                          message: 'Try another filter.',
                          actionLabel: 'Show All',
                          onAction: () => setState(() => _filter = 'All'),
                        )
                      : LayoutBuilder(
                          builder: (context, c) {
                            final columns = c.maxWidth >= 600 ? 3 : 2;
                            return GridView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                AppSizes.screenPadding,
                                10,
                                AppSizes.screenPadding,
                                24,
                              ),
                              itemCount: items.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    crossAxisSpacing: 14,
                                    mainAxisSpacing: 18,
                                    mainAxisExtent: _cardHeight(
                                      c.maxWidth,
                                      columns,
                                    ),
                                  ),
                              itemBuilder: (_, i) => ShoppableProductCard(
                                product: items[i],
                                onHeart: () => _remove(items[i]),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  /// Image (aspect 0.92) + name, price, badge and button rows.
  double _cardHeight(double width, int columns) {
    final cardWidth =
        (width - AppSizes.screenPadding * 2 - 14 * (columns - 1)) / columns;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return cardWidth / 0.92 + 8 + (20 + 4 + 22 + 6 + 20) * textScale + 60;
  }
}
