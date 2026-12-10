import 'package:flutter/material.dart';
import '../../core/utils/media_url.dart';
import '../../models/api/media_dtos.dart';
import '../../services/banner_api.dart';
import '../../services/trending_api.dart';
import '../../widgets/common/app_media.dart';
import '../../widgets/common/product_image.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../providers/product_provider.dart';
import '../../widgets/common/category_chip.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/product/filter_sort_sheet.dart';
import '../../widgets/product/product_card.dart';
import 'widgets/shop_sheets.dart';

/// Screen 1 — Shop / Product Listing (reference 2.png). App launch screen.
class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: NexstyloAppBar(
        showSearch: true,
        showWishlist: true,
        showBag: true,
        onSearch: () => Navigator.pushNamed(context, AppRoutes.search),
        onWishlist: () => ShopSheets.wishlistInfo(context),
      ),
      bottomNavigationBar: NexstyloBottomNavigation.shop(context),
      body: SafeArea(
        top: false,
        child: Consumer<ProductProvider>(
          builder: (context, provider, _) {
            final products = provider.filtered;
            return Column(
              children: [
                if (provider.remote) const _HeroBanners(),
                if (provider.remote) const _CombosEntry(),
                if (provider.remote) const _TrendingVideos(),
                const SizedBox(height: 12),
                _CategoryRow(provider: provider),
                const SizedBox(height: 12),
                _Toolbar(provider: provider),
                const SizedBox(height: 4),
                Expanded(
                  child: products.isEmpty && provider.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : products.isEmpty && provider.loadError != null
                      ? EmptyStateWidget(
                          icon: Icons.cloud_off_rounded,
                          title: 'Could not load products',
                          message: provider.loadError!,
                          actionLabel: 'Retry',
                          onAction: provider.loadCatalog,
                        )
                      : products.isEmpty
                      ? EmptyStateWidget(
                          icon: Icons.search_off_rounded,
                          title: 'No products found',
                          message:
                              'Try a different category or clear your filters.',
                          actionLabel: 'Clear Filters',
                          onAction: () {
                            provider.clearFilters();
                            provider.setCategory('All');
                          },
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(
                            AppSizes.screenPadding,
                            8,
                            AppSizes.screenPadding,
                            20,
                          ),
                          itemCount: products.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 18,
                                childAspectRatio: productCardAspectRatio(
                                  context,
                                ),
                              ),
                          itemBuilder: (context, i) =>
                              ProductCard(product: products[i]),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final ProductProvider provider;
  const _CategoryRow({required this.provider});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
        itemCount: provider.categoryChips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final cat = provider.categoryChips[i];
          return CategoryChip(
            label: cat,
            selected: provider.category == cat,
            onTap: () => provider.setCategory(cat),
          );
        },
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  final ProductProvider provider;
  const _Toolbar({required this.provider});

  @override
  Widget build(BuildContext context) {
    final count = provider.resultCount;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$count Product${count == 1 ? '' : 's'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
          _toolbarButton(
            Icons.swap_vert_rounded,
            'Sort',
            () => _openSheet(context, FilterSection.sort),
            highlight: provider.shopFilter.isSorted,
          ),
          Container(
            height: 20,
            width: 1,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            color: AppColors.border,
          ),
          _toolbarButton(
            Icons.tune_rounded,
            provider.shopFilter.activeCount > 0
                ? 'Filter (${provider.shopFilter.activeCount})'
                : 'Filter',
            () => _openSheet(context, FilterSection.category),
            highlight: provider.hasActiveFilters,
          ),
        ],
      ),
    );
  }

  /// Filters & Sort sheet (screen 18) wired to the Shop catalogue.
  Future<void> _openSheet(BuildContext context, FilterSection section) async {
    final result = await showFilterSortSheet(
      context,
      initial: provider.shopFilter,
      initialSection: section,
      resultCount: (f) => provider.filteredWith(f).length,
      brands: ({for (final p in provider.all) p.brand}.toList()..sort()),
    );
    if (result != null) provider.applyShopFilter(result);
  }

  Widget _toolbarButton(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool highlight = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: highlight ? AppColors.discountRed : AppColors.primaryText,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: highlight ? AppColors.discountRed : AppColors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}

/// `GET banners/home` hero banners (images only; videos are skipped).
class _HeroBanners extends StatefulWidget {
  const _HeroBanners();

  @override
  State<_HeroBanners> createState() => _HeroBannersState();
}

class _HeroBannersState extends State<_HeroBanners> {
  List<BannerMedia> _banners = const [];

  @override
  void initState() {
    super.initState();
    BannerApi.home().then((h) {
      if (!mounted) return;
      final images = h.heroBanners
          .where((b) => !b.isEmpty && b.mobileKind == MediaKind.image)
          .toList();
      if (images.isNotEmpty) setState(() => _banners = images);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_banners.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        height: 140,
        child: PageView.builder(
          controller: PageController(viewportFraction: 0.92),
          itemCount: _banners.length,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              child: ProductImage(assetPath: _banners[i].mobileFirst),
            ),
          ),
        ),
      ),
    );
  }
}

/// Trending videos strip (`GET trending-videos`); tap plays the clip in a
/// sheet with a link to the linked product.
class _TrendingVideos extends StatefulWidget {
  const _TrendingVideos();

  @override
  State<_TrendingVideos> createState() => _TrendingVideosState();
}

class _TrendingVideosState extends State<_TrendingVideos> {
  List<ApiTrendingVideo> _videos = const [];

  @override
  void initState() {
    super.initState();
    TrendingApi.videos().then((v) {
      if (mounted && v.isNotEmpty) setState(() => _videos = v);
    });
  }

  void _open(ApiTrendingVideo v) {
    final sku = v.linkedProduct?.productId ?? '';
    final name = v.linkedProduct?.name ?? '';
    final products = context.read<ProductProvider>().all;
    final product = sku.isEmpty
        ? null
        : products.where((p) => p.id == sku).firstOrNull;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      builder: (sheet) => SizedBox(
        height: MediaQuery.of(sheet).size.height * 0.85,
        child: Column(
          children: [
            Expanded(
              child: AppVideoPlayer(
                url: buildImageUrl(v.videoKey),
                fit: BoxFit.contain,
                autoPlay: true,
                loop: true,
              ),
            ),
            if (product != null)
              SafeArea(
                top: false,
                child: ListTile(
                  title: Text(
                    name.isEmpty ? product.name : name,
                    style: const TextStyle(color: Colors.white),
                  ),
                  trailing: const Text(
                    'View product',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(sheet);
                    Navigator.pushNamed(
                      context,
                      AppRoutes.productDetails,
                      arguments: product,
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_videos.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        height: 84,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.screenPadding,
          ),
          itemCount: _videos.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            final v = _videos[i];
            return GestureDetector(
              onTap: () => _open(v),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                child: SizedBox(
                  width: 64,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ProductImage(
                        assetPath: v.linkedProduct?.mainimage ?? '',
                      ),
                      const Center(
                        child: Icon(
                          Icons.play_circle_fill_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Entry to the combo offers (`GET combos`).
class _CombosEntry extends StatelessWidget {
  const _CombosEntry();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        10,
        AppSizes.screenPadding,
        0,
      ),
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, AppRoutes.combos),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.lightPink,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          ),
          child: Row(
            children: const [
              Icon(Icons.local_offer_outlined, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Combo offers · bundle & save',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
              Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
