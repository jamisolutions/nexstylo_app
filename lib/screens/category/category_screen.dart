import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_nav.dart';
import '../../core/routes/app_routes.dart';
import '../../data/mock_products.dart';
import '../../models/product_filter.dart';
import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/product_image.dart';
import '../../widgets/product/filter_sort_sheet.dart';
import '../../widgets/product/listing_product_card.dart';
import '../../widgets/product/listing_toolbar.dart';
import '../notifications/notification_navigation.dart';

/// Which slice of the catalogue a category screen shows. `null` = any.
@immutable
class CategoryArgs {
  final String? gender; // Men / Women / Kids / Unisex
  final String? type; // T-shirts, Shirts, Footwear, ...

  const CategoryArgs({this.gender, this.type});

  /// Reference 17.png.
  static const menTshirts = CategoryArgs(gender: 'Men', type: 'T-shirts');

  String get typeLabel => type == 'T-shirts' ? 'T-Shirts' : (type ?? '');

  String get title {
    if (gender != null && type != null) {
      return gender == 'Kids' ? 'Kids\' $typeLabel' : '$gender\'s $typeLabel';
    }
    if (gender != null) {
      return gender == 'Kids' ? 'Kids\' Collection' : '$gender\'s Collection';
    }
    return typeLabel.isEmpty ? 'All Products' : typeLabel;
  }

  String get subtitle {
    switch (type) {
      case 'T-shirts':
        return 'Casual comfort, everyday style.';
      case 'Footwear':
        return 'Step out in comfort and style.';
      case 'Bags':
        return 'Carry your essentials in style.';
      case 'Accessories':
        return 'The finishing touch for every look.';
    }
    switch (gender) {
      case 'Men':
        return 'Everyday essentials to statement pieces.';
      case 'Women':
        return 'Fresh styles for every occasion.';
      case 'Kids':
        return 'Playful, comfy styles for little ones.';
    }
    return 'Explore the full NEXSTYLO range.';
  }

  /// Style chips (T-shirts) vs. type chips (everything else).
  bool get usesStyleChips => type == 'T-shirts';
}

/// Screen 17 — category listing (reference 17.png: Men's T-Shirts).
/// Also serves Men / Women / Kids / Footwear / Bags / Accessories opened
/// from Search › Shop by Category.
class CategoryScreen extends StatefulWidget {
  final CategoryArgs args;
  const CategoryScreen({super.key, required this.args});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  String _chip = 'All';
  ProductFilter _filter = const ProductFilter();
  bool _grid = true;

  /// SKUs matching the selected colours / sizes (backend answer), or null.
  Set<String>? _serverIds;
  final _toolbarKey = GlobalKey();

  CategoryArgs get _args => widget.args;

  /// Relevance order for the category: grouped by style chip order
  /// (T-shirts, as in 17.png), then most popular first.
  List<Product> _ordered(List<Product> base) {
    int styleRank(Product p) {
      final i = FilterOptions.tshirtStyles.indexOf(p.style);
      return i < 0 ? 99 : i;
    }

    final list = [...base];
    list.sort((a, b) {
      if (_args.usesStyleChips) {
        final s = styleRank(a).compareTo(styleRank(b));
        if (s != 0) return s;
      }
      return b.monthlyBought.compareTo(a.monthlyBought);
    });
    return list;
  }

  /// Products matching the selected style / type chip (before filters).
  List<Product> _chipFiltered(List<Product> base) {
    if (_chip == 'All') return base;
    return base
        .where((p) => _args.usesStyleChips ? p.style == _chip : p.type == _chip)
        .toList();
  }

  List<String> _chips(List<Product> base) {
    if (_args.usesStyleChips) return FilterOptions.tshirtStyles;
    final types = <String>[];
    for (final p in base) {
      if (p.type.isNotEmpty && !types.contains(p.type)) types.add(p.type);
    }
    return types.length > 1 ? ['All', ...types] : const [];
  }

  Set<FilterSection> get _hidden => {
    if (_args.gender != null) FilterSection.gender,
    if (_args.type != null) FilterSection.category,
  };

  Future<void> _openSheet(List<Product> base, FilterSection section) async {
    final brands = {for (final p in base) p.brand}.toList()..sort();
    final result = await showFilterSortSheet(
      context,
      initial: _filter,
      initialSection: section,
      hidden: _hidden,
      resultCount: (f) => f.apply(base).length,
      brands: brands.isEmpty ? const ['NEXSTYLO'] : brands,
    );
    if (result != null && mounted) {
      setState(() => _filter = result);
      _refreshServerIds();
    }
  }

  Future<void> _refreshServerIds() async {
    final f = _filter;
    final ids = await context.read<ProductProvider>().idsForFilter(
      _args.type,
      f,
    );
    if (mounted && identical(_filter, f)) setState(() => _serverIds = ids);
  }

  void _scrollToProducts() {
    final ctx = _toolbarKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final base = _ordered(
      provider.inCategory(gender: _args.gender, type: _args.type),
    );
    final chipBase = _chipFiltered(base);
    final serverIds = _serverIds;
    final products = _filter
        .apply(chipBase)
        .where((p) => serverIds == null || serverIds.contains(p.id))
        .toList();
    final chips = _chips(base);

    return Scaffold(
      appBar: NexstyloAppBar(
        showBack: true,
        showSearch: true,
        showBag: true,
        onSearch: () => Navigator.pushNamed(context, AppRoutes.search),
      ),
      bottomNavigationBar: NexstyloBottomNavigation.tabs(context),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 360 ? 3 : 2;
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _header(products.length)),
              if (_banner() case final banner?)
                SliverToBoxAdapter(child: banner),
              if (chips.isNotEmpty)
                SliverToBoxAdapter(child: _chipRow(chips, base)),
              SliverToBoxAdapter(
                child: Container(
                  key: _toolbarKey,
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: const BoxDecoration(
                    border: Border.symmetric(
                      horizontal: BorderSide(color: AppColors.border),
                    ),
                  ),
                  child: ListingToolbar(
                    spread: true,
                    sortActive: _filter.isSorted,
                    filterCount: _filter.activeCount,
                    onSort: () => _openSheet(chipBase, FilterSection.sort),
                    onFilter: () => _openSheet(
                      chipBase,
                      _hidden.contains(FilterSection.category)
                          ? FilterSection.size
                          : FilterSection.category,
                    ),
                    trailing: _ViewToggle(
                      grid: _grid,
                      onChanged: (g) => setState(() => _grid = g),
                    ),
                  ),
                ),
              ),
              if (products.isEmpty)
                SliverToBoxAdapter(child: _empty(base.isEmpty))
              else if (_grid)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                  sliver: SliverToBoxAdapter(
                    child: EqualHeightGrid(
                      columns: columns,
                      spacing: 8,
                      runSpacing: 10,
                      children: [
                        for (final p in products)
                          ListingProductCard(
                            product: p,
                            compact: columns == 3,
                            imageAspectRatio: 1.07,
                          ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.screenPadding,
                    12,
                    AppSizes.screenPadding,
                    24,
                  ),
                  sliver: SliverList.separated(
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) =>
                        ListingProductTile(product: products[i]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------

  Widget _header(int count) {
    final crumbs = <(String, VoidCallback?)>[
      ('Home', () => AppNav.home(context)),
      if (_args.gender != null)
        (
          _args.gender!,
          _args.type != null
              ? () => Navigator.pushReplacementNamed(
                  context,
                  AppRoutes.category,
                  arguments: CategoryArgs(gender: _args.gender),
                )
              : null,
        ),
      if (_args.type != null) (_args.typeLabel, null),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        14,
        AppSizes.screenPadding,
        14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var i = 0; i < crumbs.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.secondaryText,
                    ),
                  ),
                GestureDetector(
                  onTap: crumbs[i].$2,
                  child: Text(
                    crumbs[i].$1,
                    style: TextStyle(
                      fontSize: 14.5,
                      color: i == crumbs.length - 1
                          ? AppColors.primaryText
                          : AppColors.secondaryText,
                      fontWeight: i == crumbs.length - 1
                          ? FontWeight.w500
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _args.title,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _args.subtitle,
                      style: const TextStyle(
                        fontSize: 14.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 22),
                child: Text(
                  '$count Product${count == 1 ? '' : 's'}',
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// T-shirts → "Everyday T-Shirts" banner (scrolls to the grid). Men →
  /// the same banner opening Men's T-Shirts. Women → Trendy Tops collection.
  Widget? _banner() {
    if (_args.usesStyleChips) {
      return _CategoryBanner(
        eyebrow: 'EVERYDAY',
        title: 'T-SHIRTS',
        subtitle: 'Style that fits your vibe.',
        image: AppAssets.tshirtsCategoryBanner,
        background: const Color(0xFFE2D3CA),
        onShopNow: _scrollToProducts,
      );
    }
    if (_args.gender == 'Men' && _args.type == null) {
      return _CategoryBanner(
        eyebrow: 'EVERYDAY',
        title: 'T-SHIRTS',
        subtitle: 'Style that fits your vibe.',
        image: AppAssets.tshirtsCategoryBanner,
        background: const Color(0xFFE2D3CA),
        onShopNow: () => Navigator.pushNamed(
          context,
          AppRoutes.category,
          arguments: CategoryArgs.menTshirts,
        ),
      );
    }
    if (_args.gender == 'Women' && _args.type == null) {
      return _CategoryBanner(
        eyebrow: 'NEW SEASON',
        title: 'TRENDY TOPS',
        subtitle: 'Fresh picks for every day.',
        image: AppAssets.trendyTopsSearchBanner,
        background: const Color(0xFFF7D5D7),
        onShopNow: () => NotificationNavigation.shopCollection(
          context,
          category: kTrendyTopsCategory,
        ),
      );
    }
    return null;
  }

  Widget _chipRow(List<String> chips, List<Product> base) {
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          AppSizes.screenPadding,
          10,
          AppSizes.screenPadding,
          6,
        ),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final c = chips[i];
          return _TypeChip(
            label: c,
            icon: c == 'All' ? Icons.grid_view_rounded : _iconFor(c),
            selected: _chip == c,
            onTap: () => setState(() => _chip = c),
          );
        },
      ),
    );
  }

  IconData _iconFor(String chip) {
    switch (chip) {
      case 'Full Sleeve':
      case 'Shirts':
        return Icons.dry_cleaning_outlined;
      case 'Jeans':
      case 'Trousers':
        return Icons.straighten_rounded;
      case 'Dresses':
        return Icons.woman_outlined;
      case 'Footwear':
        return Icons.ice_skating_outlined;
      case 'Bags':
        return Icons.shopping_bag_outlined;
      case 'Accessories':
        return Icons.watch_outlined;
      default:
        return Icons.checkroom_rounded;
    }
  }

  Widget _empty(bool categoryEmpty) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 40),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 56,
            color: AppColors.border,
          ),
          const SizedBox(height: 12),
          Text(
            categoryEmpty
                ? 'No products in this category yet'
                : 'No products match your selection',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          if (!categoryEmpty) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => setState(() {
                _chip = 'All';
                _filter = const ProductFilter();
              }),
              style: OutlinedButton.styleFrom(minimumSize: const Size(180, 46)),
              child: const Text('Clear Filters'),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryBanner extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  final String image;
  final Color background;
  final VoidCallback onShopNow;

  const _CategoryBanner({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.image,
    required this.background,
    required this.onShopNow,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSizes.screenH,
      child: GestureDetector(
        onTap: onShopNow,
        child: Container(
          height: 170,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(14),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * 0.62,
                  ),
                  child: AspectRatio(
                    aspectRatio: 465 / 278,
                    child: ProductImage(
                      assetPath: image,
                      alignment: Alignment.centerRight,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      eyebrow,
                      style: const TextStyle(
                        fontSize: 12,
                        letterSpacing: 4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(fontSize: 13)),
                    const Spacer(),
                    SizedBox(
                      height: 38,
                      child: ElevatedButton(
                        onPressed: onShopNow,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Shop Now'),
                            SizedBox(width: 6),
                            Icon(Icons.arrow_forward_rounded, size: 16),
                          ],
                        ),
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

class _TypeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.white : AppColors.primaryText;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 78,
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryBlack : AppColors.lightGrey,
            borderRadius: BorderRadius.circular(40),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: fg),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(fontSize: 12, color: fg),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ViewToggle extends StatelessWidget {
  final bool grid;
  final ValueChanged<bool> onChanged;
  const _ViewToggle({required this.grid, required this.onChanged});

  Widget _btn(IconData icon, bool selected, VoidCallback onTap, String tip) {
    return Tooltip(
      message: tip,
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 40,
            height: 36,
            decoration: BoxDecoration(
              color: selected ? AppColors.primaryBlack : AppColors.lightGrey,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 20,
              color: selected ? AppColors.white : AppColors.secondaryText,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(width: 8),
        _btn(Icons.grid_view_rounded, grid, () => onChanged(true), 'Grid view'),
        const SizedBox(width: 6),
        _btn(
          Icons.view_list_rounded,
          !grid,
          () => onChanged(false),
          'List view',
        ),
      ],
    );
  }
}
