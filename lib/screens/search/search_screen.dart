import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/mock_products.dart';
import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/price_widget.dart';
import '../../widgets/common/product_image.dart';
import '../category/category_screen.dart';
import '../notifications/notification_navigation.dart';
import 'widgets/search_field.dart';

/// Popular search chips (reference 14.png).
const List<String> kPopularSearches = [
  't-shirts',
  'shirts',
  'dresses',
  'jeans',
  'sneakers',
  'kurtis',
  'jackets',
  'heels',
  'bags',
  'watches',
];

/// A "Shop by Category" tile.
class _CategoryTile {
  final String label;
  final String image;
  final CategoryArgs args;
  const _CategoryTile(this.label, this.image, this.args);
}

const List<_CategoryTile> _categoryTiles = [
  _CategoryTile('Men', AppAssets.catMen, CategoryArgs(gender: 'Men')),
  _CategoryTile('Women', AppAssets.catWomen, CategoryArgs(gender: 'Women')),
  _CategoryTile('Kids', AppAssets.catKids, CategoryArgs(gender: 'Kids')),
  _CategoryTile(
    'Footwear',
    AppAssets.catFootwear,
    CategoryArgs(type: 'Footwear'),
  ),
  _CategoryTile('Bags', AppAssets.catBags, CategoryArgs(type: 'Bags')),
  _CategoryTile(
    'Accessories',
    AppAssets.catAccessories,
    CategoryArgs(type: 'Accessories'),
  ),
];

/// Opens Search Results (screen 15) for [query] and records it as recent.
void openSearchResults(BuildContext context, String query) {
  final q = query.trim();
  if (q.isEmpty) return;
  context.read<ProductProvider>().addRecentSearch(q);
  Navigator.pushNamed(context, AppRoutes.searchResults, arguments: q);
}

/// Screen 14 — Search (reference 14.png).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      setState(() {});
      _debounce?.cancel();
      final q = _controller.text.trim();
      if (q.isEmpty) return;
      // Live suggestions come from the backend (`GET search/quick`).
      _debounce = Timer(const Duration(milliseconds: 250), () {
        if (mounted) context.read<ProductProvider>().loadQuick(q);
      });
    });
  }

  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit(String q) {
    if (q.trim().isEmpty) return;
    _focus.unfocus();
    openSearchResults(context, q);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final query = _controller.text.trim();
    return Scaffold(
      appBar: NexstyloAppBar(
        showBack: true,
        showSearch: true,
        showBag: true,
        onSearch: () =>
            query.isEmpty ? _focus.requestFocus() : _submit(_controller.text),
      ),
      bottomNavigationBar: NexstyloBottomNavigation.tabs(context),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(0, 18, 0, 24),
        children: [
          Padding(
            padding: AppSizes.screenH,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Search',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Find your favorite styles, brands and more.',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 18),
                SearchField(
                  controller: _controller,
                  focusNode: _focus,
                  onSubmitted: _submit,
                  onClear: () {
                    _controller.clear();
                    _focus.requestFocus();
                  },
                ),
              ],
            ),
          ),
          if (query.isNotEmpty)
            _Suggestions(
              query: query,
              products: provider.suggestionsFor(query),
              onSearch: () => _submit(query),
            ),
          if (provider.recentSearches.isNotEmpty) ...[
            _SectionHeader(
              title: 'Recent Searches',
              action: 'Clear All',
              underline: true,
              onAction: provider.clearRecentSearches,
            ),
            Padding(
              padding: AppSizes.screenH,
              child: Column(
                children: [
                  for (final r in provider.recentSearches)
                    _RecentTile(
                      text: r,
                      onTap: () => _submit(r),
                      onFill: () {
                        _controller.text = r;
                        _controller.selection = TextSelection.collapsed(
                          offset: r.length,
                        );
                        _focus.requestFocus();
                      },
                    ),
                ],
              ),
            ),
          ],
          const _SectionHeader(title: 'Popular Searches'),
          Padding(
            padding: AppSizes.screenH,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final p in kPopularSearches)
                  _PillChip(label: p, onTap: () => _submit(p)),
              ],
            ),
          ),
          _SectionHeader(
            title: 'Shop by Category',
            action: 'View All',
            onAction: () => NotificationNavigation.shopCollection(context),
          ),
          SizedBox(
            height: 160,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _categoryTiles.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _CategoryCard(tile: _categoryTiles[i]),
            ),
          ),
          _SectionHeader(
            title: 'Trending Right Now',
            action: 'View All',
            onAction: () => NotificationNavigation.shopCollection(context),
          ),
          Padding(
            padding: AppSizes.screenH,
            child: _TrendingRow(products: provider.all),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final bool underline;
  final VoidCallback? onAction;

  const _SectionHeader({
    required this.title,
    this.action,
    this.underline = false,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        26,
        AppSizes.screenPadding,
        12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
          if (action != null)
            InkWell(
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  action!,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    decoration: underline ? TextDecoration.underline : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Live product suggestions while typing.
class _Suggestions extends StatelessWidget {
  final String query;
  final List<Product> products;
  final VoidCallback onSearch;

  const _Suggestions({
    required this.query,
    required this.products,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        12,
        AppSizes.screenPadding,
        0,
      ),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            ListTile(
              dense: true,
              leading: const Icon(Icons.search_rounded),
              title: Text.rich(
                TextSpan(
                  text: 'Search for ',
                  children: [
                    TextSpan(
                      text: '"$query"',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                style: const TextStyle(fontSize: 14),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: onSearch,
            ),
            if (products.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Text(
                  'No matching products yet — try another word.',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
              ),
            for (final p in products) ...[
              const Divider(height: 1),
              ListTile(
                dense: true,
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    width: 38,
                    height: 44,
                    child: ProductImage(assetPath: p.images.first),
                  ),
                ),
                title: Text(
                  p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${p.gender} · ${p.type}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: PriceWidget(
                  priceP: p.priceP,
                  mrpP: p.mrpP,
                  priceSize: 13,
                  showMrp: false,
                ),
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.productDetails,
                  arguments: p,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecentTile extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final VoidCallback onFill;

  const _RecentTile({
    required this.text,
    required this.onTap,
    required this.onFill,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.lightGrey,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Row(
              children: [
                const Icon(
                  Icons.history_rounded,
                  size: 22,
                  color: AppColors.secondaryText,
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15.5),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit search "$text"',
                  onPressed: onFill,
                  icon: const Icon(Icons.north_west_rounded, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PillChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PillChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.lightGrey,
      borderRadius: BorderRadius.circular(100),
      child: InkWell(
        borderRadius: BorderRadius.circular(100),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          child: Text(label, style: const TextStyle(fontSize: 15)),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final _CategoryTile tile;
  const _CategoryCard({required this.tile});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.category,
        arguments: tile.args,
      ),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 112,
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 112,
                height: 120,
                child: ProductImage(assetPath: tile.image),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tile.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

/// Trendy Tops + Best of Sneakers promotional banners. Offer copy is derived
/// from the catalogue so it never drifts from the real prices.
class _TrendingRow extends StatelessWidget {
  final List<Product> products;
  const _TrendingRow({required this.products});

  @override
  Widget build(BuildContext context) {
    final tops = products.where(
      (p) => p.categories.contains(kTrendyTopsCategory),
    );
    final minTop = tops.isEmpty
        ? 0
        : tops.map((p) => p.priceP).reduce((a, b) => a < b ? a : b);
    final shoes = products.where((p) => p.type == 'Footwear');
    final maxOff = shoes.isEmpty
        ? 0
        : shoes.map((p) => p.discountPercent).reduce((a, b) => a > b ? a : b);
    return Row(
      children: [
        Expanded(
          child: _PromoBanner(
            title: 'Trendy\nTops',
            subtitle: minTop > 0
                ? 'Starting at ${CurrencyFormatter.fromPaise(minTop)}'
                : 'New styles weekly',
            image: AppAssets.trendyTopsSearchBanner,
            background: const Color(0xFFF7D5D7),
            onShopNow: () => NotificationNavigation.shopCollection(
              context,
              category: kTrendyTopsCategory,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _PromoBanner(
            title: 'Best of\nSneakers',
            subtitle: maxOff > 0 ? 'Up to $maxOff% OFF' : 'Fresh drops',
            image: AppAssets.sneakersSearchBanner,
            background: const Color(0xFFE6EDFA),
            onShopNow: () => openSearchResults(context, 'sneakers'),
          ),
        ),
      ],
    );
  }
}

class _PromoBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final String image;
  final Color background;
  final VoidCallback onShopNow;

  const _PromoBanner({
    required this.title,
    required this.subtitle,
    required this.image,
    required this.background,
    required this.onShopNow,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onShopNow,
      child: Container(
        height: 168,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            children: [
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: box.maxWidth * 0.52,
                // Fade the photo's left edge into the banner colour.
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const LinearGradient(
                    colors: [Colors.transparent, Colors.black],
                    stops: [0, 0.3],
                  ).createShader(r),
                  child: ProductImage(assetPath: image, fit: BoxFit.cover),
                ),
              ),
              Container(
                width: box.maxWidth * 0.62,
                padding: const EdgeInsets.fromLTRB(12, 14, 0, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(subtitle, style: const TextStyle(fontSize: 11.5)),
                    const Spacer(),
                    SizedBox(
                      height: 34,
                      child: ElevatedButton(
                        onPressed: onShopNow,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Text('Shop Now'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
