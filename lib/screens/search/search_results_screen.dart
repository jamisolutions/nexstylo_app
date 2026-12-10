import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/product_filter.dart';
import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/product/filter_sort_sheet.dart';
import '../../widgets/product/listing_product_card.dart';
import '../../widgets/product/listing_toolbar.dart';
import 'search_screen.dart';
import 'widgets/search_field.dart';

/// Screen 15 — Search Results (reference 15.png). Results come from
/// [ProductProvider.searchCatalogue]; the Filters & Sort sheet (screen 16) refines
/// them. Counts are always computed from the catalogue.
class SearchResultsScreen extends StatefulWidget {
  final String query;
  const SearchResultsScreen({super.key, required this.query});

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  late final _controller = TextEditingController(text: widget.query);
  final _focus = FocusNode();
  late String _query = widget.query.trim();
  ProductFilter _filter = const ProductFilter();

  /// Product ids that come in the selected sizes (backend answer), or null
  /// when no size filter is active / it could not be determined.
  Set<String>? _sizeIds;

  @override
  void initState() {
    super.initState();
    context.read<ProductProvider>().searchRemote(_query);
  }

  Future<void> _refreshSizeIds() async {
    final sizes = _filter.sizes;
    if (sizes.isEmpty) {
      if (_sizeIds != null) setState(() => _sizeIds = null);
      return;
    }
    final ids = await context.read<ProductProvider>().idsWithSizes(
      _query,
      sizes,
    );
    if (mounted && _filter.sizes == sizes) setState(() => _sizeIds = ids);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit(String value) {
    final q = value.trim();
    if (q.isEmpty) return;
    context.read<ProductProvider>().addRecentSearch(q);
    _focus.unfocus();
    setState(() {
      _query = q;
      _filter = const ProductFilter(); // a new search starts unfiltered
      _sizeIds = null;
    });
    context.read<ProductProvider>().searchRemote(q);
  }

  Future<void> _openSheet(List<Product> base, FilterSection section) async {
    final brands = {for (final p in base) p.brand}.toList()..sort();
    final result = await showFilterSortSheet(
      context,
      initial: _filter,
      initialSection: section,
      resultCount: (f) => f.apply(base).length,
      brands: brands.isEmpty ? const ['NEXSTYLO'] : brands,
    );
    if (result != null && mounted) {
      setState(() => _filter = result);
      _refreshSizeIds();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final base = provider.searchCatalogue(_query);
    final sizeIds = _sizeIds;
    final results = _filter
        .apply(base)
        .where((p) => sizeIds == null || sizeIds.contains(p.id))
        .toList();
    final genderBase = base.where(
      (p) => _filter.matches(p, ignoreGender: true),
    );
    int countFor(String g) => genderBase.where((p) => p.gender == g).length;
    final selectedGender = _filter.genders.length == 1
        ? _filter.genders.first
        : (_filter.genders.isEmpty ? 'All' : null);

    return Scaffold(
      appBar: NexstyloAppBar(
        showBack: true,
        showSearch: true,
        showBag: true,
        onSearch: () => _focus.requestFocus(),
      ),
      bottomNavigationBar: NexstyloBottomNavigation.tabs(context),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.only(top: 14, bottom: 24),
        children: [
          Padding(
            padding: AppSizes.screenH,
            child: SearchField(
              controller: _controller,
              focusNode: _focus,
              onSubmitted: _submit,
              onClear: () {
                _controller.clear();
                _focus.requestFocus();
              },
            ),
          ),
          const SizedBox(height: 14),
          ListingToolbar(
            leading: Text.rich(
              TextSpan(
                text:
                    '${results.length} result${results.length == 1 ? '' : 's'} for ',
                children: [TextSpan(text: '“$_query”')],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14.5,
                color: AppColors.secondaryText,
              ),
            ),
            sortActive: _filter.isSorted,
            filterCount: _filter.activeCount,
            onSort: () => _openSheet(base, FilterSection.sort),
            onFilter: () => _openSheet(base, FilterSection.category),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: AppSizes.screenH,
              children: [
                for (final g in ['All', ...FilterOptions.genders])
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: _CountChip(
                      label:
                          '$g (${g == 'All' ? genderBase.length : countFor(g)})',
                      selected: selectedGender == g,
                      onTap: () => setState(
                        () => _filter = _filter.copyWith(
                          genders: g == 'All' ? const {} : {g},
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_query.isEmpty)
            const _Message(
              icon: Icons.search_rounded,
              title: 'Search NEXSTYLO',
              message: 'Type a product, category or colour to get started.',
            )
          else if (results.isEmpty)
            _NoResults(
              query: _query,
              // Matches exist but the filters exclude them all.
              filteredOut: base.isNotEmpty,
              onClearFilters: () =>
                  setState(() => _filter = const ProductFilter()),
              onSearch: (q) {
                _controller.text = q;
                _submit(q);
              },
            )
          else
            Padding(
              padding: AppSizes.screenH,
              child: EqualHeightGrid(
                columns: 2,
                spacing: 10,
                runSpacing: 14,
                children: [
                  for (final p in results) ListingProductCard(product: p),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _CountChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryBlack : AppColors.lightGrey,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: selected ? AppColors.white : AppColors.primaryText,
            ),
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  const _Message({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 20),
      child: Column(
        children: [
          Icon(icon, size: 56, color: AppColors.border),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.secondaryText),
          ),
          if (action != null) ...[const SizedBox(height: 18), action!],
        ],
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  final String query;
  final bool filteredOut;
  final VoidCallback onClearFilters;
  final ValueChanged<String> onSearch;
  const _NoResults({
    required this.query,
    required this.filteredOut,
    required this.onClearFilters,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    if (filteredOut) {
      return _Message(
        icon: Icons.filter_alt_off_outlined,
        title: 'No products match these filters',
        message: 'Try removing a filter or widening the price range.',
        action: OutlinedButton(
          onPressed: onClearFilters,
          style: OutlinedButton.styleFrom(minimumSize: const Size(180, 46)),
          child: const Text('Clear Filters'),
        ),
      );
    }
    return _Message(
      icon: Icons.search_off_rounded,
      title: 'No results for “$query”',
      message: 'Check the spelling or try one of these popular searches.',
      action: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final p in kPopularSearches.where((p) => p != query).take(5))
            ActionChip(
              label: Text(p),
              backgroundColor: AppColors.lightGrey,
              side: BorderSide.none,
              shape: const StadiumBorder(),
              onPressed: () => onSearch(p),
            ),
        ],
      ),
    );
  }
}
