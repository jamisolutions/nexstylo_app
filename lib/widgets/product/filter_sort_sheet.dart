import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/product_filter.dart';

/// Sections of the Filters & Sort sheet, in rail order.
enum FilterSection {
  sort,
  category,
  gender,
  size,
  color,
  price,
  brand,
  discount,
  rating,
  availability,
}

extension FilterSectionX on FilterSection {
  String get label {
    switch (this) {
      case FilterSection.sort:
        return 'Sort By';
      case FilterSection.category:
        return 'Category';
      case FilterSection.gender:
        return 'Gender';
      case FilterSection.size:
        return 'Size';
      case FilterSection.color:
        return 'Color';
      case FilterSection.price:
        return 'Price Range';
      case FilterSection.brand:
        return 'Brand';
      case FilterSection.discount:
        return 'Discount';
      case FilterSection.rating:
        return 'Rating';
      case FilterSection.availability:
        return 'Availability';
    }
  }

  IconData get icon {
    switch (this) {
      case FilterSection.sort:
        return Icons.swap_vert_rounded;
      case FilterSection.category:
        return Icons.sell_outlined;
      case FilterSection.gender:
        return Icons.wc_rounded;
      case FilterSection.size:
        return Icons.straighten_rounded;
      case FilterSection.color:
        return Icons.palette_outlined;
      case FilterSection.price:
        return Icons.currency_rupee_rounded;
      case FilterSection.brand:
        return Icons.verified_outlined;
      case FilterSection.discount:
        return Icons.percent_rounded;
      case FilterSection.rating:
        return Icons.star_border_rounded;
      case FilterSection.availability:
        return Icons.inventory_2_outlined;
    }
  }
}

/// Opens the Filters & Sort sheet (reference 16.png). Edits are kept in a
/// pending copy: **Apply Filters** returns it, **Cancel** / dismiss returns
/// null so the caller keeps its current filter. [resultCount] previews how
/// many products the pending selection would show.
Future<ProductFilter?> showFilterSortSheet(
  BuildContext context, {
  required ProductFilter initial,
  required int Function(ProductFilter) resultCount,
  FilterSection initialSection = FilterSection.sort,
  Set<FilterSection> hidden = const {},
  List<String> brands = const ['NEXSTYLO'],
}) {
  return showModalBottomSheet<ProductFilter>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.94,
      child: FilterSortSheet(
        initial: initial,
        resultCount: resultCount,
        initialSection: initialSection,
        hidden: hidden,
        brands: brands,
      ),
    ),
  );
}

class FilterSortSheet extends StatefulWidget {
  final ProductFilter initial;
  final int Function(ProductFilter) resultCount;
  final FilterSection initialSection;
  final Set<FilterSection> hidden;
  final List<String> brands;

  const FilterSortSheet({
    super.key,
    required this.initial,
    required this.resultCount,
    this.initialSection = FilterSection.sort,
    this.hidden = const {},
    this.brands = const ['NEXSTYLO'],
  });

  @override
  State<FilterSortSheet> createState() => _FilterSortSheetState();
}

class _FilterSortSheetState extends State<FilterSortSheet> {
  late ProductFilter _f = widget.initial;
  late FilterSection _active = widget.initialSection;
  bool _showAllCategories = false;
  bool _jumping = false;
  final _scroll = ScrollController();
  final _viewportKey = GlobalKey();
  late final Map<FilterSection, GlobalKey> _keys = {
    for (final s in _sections) s: GlobalKey(),
  };

  List<FilterSection> get _sections =>
      FilterSection.values.where((s) => !widget.hidden.contains(s)).toList();

  @override
  void initState() {
    super.initState();
    // Reveal extra categories if one of them is already selected.
    _showAllCategories = _f.categories.any(
      FilterOptions.moreCategories.contains,
    );
    _scroll.addListener(_syncRail);
    if (_active != _sections.first) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpTo(_active));
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _jumpTo(FilterSection s) async {
    setState(() => _active = s);
    final ctx = _keys[s]?.currentContext;
    if (ctx == null) return;
    _jumping = true;
    await Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
    _jumping = false;
  }

  /// Highlights the rail item of the section scrolled to the top.
  void _syncRail() {
    if (_jumping) return;
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (viewport is! RenderBox) return;
    final top = viewport.localToGlobal(Offset.zero).dy;
    FilterSection current = _sections.first;
    for (final s in _sections) {
      final box = _keys[s]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      if (box.localToGlobal(Offset.zero).dy - top <= 48) current = s;
    }
    if (_scroll.position.extentAfter < 4) current = _sections.last;
    if (current != _active) setState(() => _active = current);
  }

  Set<String> _toggle(Set<String> set, String value) {
    final next = {...set};
    if (!next.add(value)) next.remove(value);
    return next;
  }

  void _update(ProductFilter f) => setState(() => _f = f);

  @override
  Widget build(BuildContext context) {
    final count = widget.resultCount(_f);
    return Column(
      children: [
        const SizedBox(height: 10),
        Container(
          width: 44,
          height: 5,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 12, 10),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Filters & Sort',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
              TextButton(
                onPressed: () => _update(const ProductFilter()),
                child: const Text(
                  'Reset All',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 142,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(10, 4, 8, 16),
                  children: [for (final s in _sections) _railItem(s)],
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: SingleChildScrollView(
                  key: _viewportKey,
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final s in _sections) ...[
                        if (s != _sections.first)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Divider(),
                          ),
                        KeyedSubtree(key: _keys[s], child: _section(s)),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            12 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, _f),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Apply Filters ($count Result${count == 1 ? '' : 's'})',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------

  bool _isActive(FilterSection s) {
    switch (s) {
      case FilterSection.sort:
        return _f.isSorted;
      case FilterSection.category:
        return _f.categories.isNotEmpty;
      case FilterSection.gender:
        return _f.genders.isNotEmpty;
      case FilterSection.size:
        return _f.sizes.isNotEmpty;
      case FilterSection.color:
        return _f.colors.isNotEmpty;
      case FilterSection.price:
        return _f.hasPriceFilter;
      case FilterSection.brand:
        return _f.brands.isNotEmpty;
      case FilterSection.discount:
        return _f.minDiscount > 0;
      case FilterSection.rating:
        return _f.minRating > 0;
      case FilterSection.availability:
        return _f.inStockOnly;
    }
  }

  Widget _railItem(FilterSection s) {
    final selected = _active == s;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? AppColors.lightGrey : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _jumpTo(s),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
            decoration: selected
                ? const BoxDecoration(
                    border: Border(
                      left: BorderSide(color: AppColors.primaryBlack, width: 2),
                    ),
                  )
                : null,
            child: Row(
              children: [
                Icon(
                  s.icon,
                  size: 20,
                  color: selected
                      ? AppColors.primaryText
                      : AppColors.secondaryText,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? AppColors.primaryText
                          : AppColors.secondaryText,
                    ),
                  ),
                ),
                if (_isActive(s))
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.discountRed,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(String text, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        ?trailing,
      ],
    ),
  );

  Widget _section(FilterSection s) {
    switch (s) {
      case FilterSection.sort:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title('Sort By'),
            for (final o in ListingSort.values) _sortOption(o),
          ],
        );
      case FilterSection.category:
        final cats = [
          ...FilterOptions.categories,
          if (_showAllCategories) ...FilterOptions.moreCategories,
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title(
              'Category',
              trailing: InkWell(
                onTap: () =>
                    setState(() => _showAllCategories = !_showAllCategories),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _showAllCategories ? 'Show Less' : 'View All',
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 13.5,
                      ),
                    ),
                    Icon(
                      _showAllCategories
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: AppColors.secondaryText,
                    ),
                  ],
                ),
              ),
            ),
            _chips(
              cats,
              _f.categories,
              (v) =>
                  _update(_f.copyWith(categories: _toggle(_f.categories, v))),
            ),
          ],
        );
      case FilterSection.gender:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title('Gender'),
            _chips(
              FilterOptions.genders,
              _f.genders,
              (v) => _update(_f.copyWith(genders: _toggle(_f.genders, v))),
            ),
          ],
        );
      case FilterSection.size:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title('Size'),
            _chips(
              FilterOptions.sizes,
              _f.sizes,
              (v) => _update(_f.copyWith(sizes: _toggle(_f.sizes, v))),
              dense: true,
            ),
          ],
        );
      case FilterSection.color:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title('Color'),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [for (final c in FilterOptions.colors) _swatch(c)],
            ),
          ],
        );
      case FilterSection.price:
        return _priceSection();
      case FilterSection.brand:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title('Brand'),
            _chips(
              widget.brands,
              _f.brands,
              (v) => _update(_f.copyWith(brands: _toggle(_f.brands, v))),
            ),
          ],
        );
      case FilterSection.discount:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title('Discount'),
            _chips(
              [for (final d in FilterOptions.discounts) '$d% and above'],
              {if (_f.minDiscount > 0) '${_f.minDiscount}% and above'},
              (v) {
                final d = int.parse(v.split('%').first);
                _update(_f.copyWith(minDiscount: _f.minDiscount == d ? 0 : d));
              },
            ),
          ],
        );
      case FilterSection.rating:
        String label(double r) => '${r.toStringAsFixed(1)}★ & above';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title('Rating'),
            _chips(
              [for (final r in FilterOptions.ratings) label(r)],
              {if (_f.minRating > 0) label(_f.minRating)},
              (v) {
                final r = FilterOptions.ratings.firstWhere(
                  (x) => label(x) == v,
                );
                _update(_f.copyWith(minRating: _f.minRating == r ? 0 : r));
              },
            ),
          ],
        );
      case FilterSection.availability:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _title('Availability'),
            _chips(
              const ['In Stock Only'],
              {if (_f.inStockOnly) 'In Stock Only'},
              (_) => _update(_f.copyWith(inStockOnly: !_f.inStockOnly)),
            ),
          ],
        );
    }
  }

  Widget _sortOption(ListingSort o) {
    final selected = _f.sort == o;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: selected ? AppColors.primaryBlack : AppColors.border,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _update(_f.copyWith(sort: o)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 24,
                  color: selected
                      ? AppColors.primaryBlack
                      : AppColors.secondaryText,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.label,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        o.description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _chips(
    List<String> options,
    Set<String> selected,
    ValueChanged<String> onTap, {
    bool dense = false,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in options)
          Semantics(
            button: true,
            selected: selected.contains(o),
            child: GestureDetector(
              onTap: () => onTap(o),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                constraints: BoxConstraints(minWidth: dense ? 44 : 0),
                padding: EdgeInsets.symmetric(
                  horizontal: dense ? 10 : 16,
                  vertical: dense ? 8 : 10,
                ),
                decoration: BoxDecoration(
                  color: selected.contains(o)
                      ? AppColors.primaryBlack
                      : AppColors.lightGrey,
                  borderRadius: BorderRadius.circular(dense ? 10 : 12),
                ),
                child: Text(
                  o,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: dense ? 12.5 : 13.5,
                    fontWeight: FontWeight.w500,
                    color: selected.contains(o)
                        ? AppColors.white
                        : AppColors.primaryText,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _swatch(FilterColor c) {
    final selected = _f.colors.contains(c.name);
    final multi = c.name == 'Multicolor';
    return Tooltip(
      message: c.name,
      child: Semantics(
        button: true,
        selected: selected,
        label: c.name,
        child: GestureDetector(
          onTap: () => _update(_f.copyWith(colors: _toggle(_f.colors, c.name))),
          child: Container(
            width: 38,
            height: 38,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppColors.primaryBlack : Colors.transparent,
                width: 2,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: multi ? null : c.color,
                gradient: multi
                    ? const SweepGradient(
                        colors: [
                          Colors.red,
                          Colors.orange,
                          Colors.yellow,
                          Colors.green,
                          Colors.blue,
                          Colors.purple,
                          Colors.red,
                        ],
                      )
                    : null,
                border: Border.all(color: AppColors.border),
              ),
              child: selected && !multi
                  ? Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: c.color.computeLuminance() > 0.5
                          ? AppColors.primaryText
                          : AppColors.white,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  Widget _priceSection() {
    String money(int rupees) => CurrencyFormatter.fromPaise(rupees * 100);
    final maxLabel = _f.maxPrice >= FilterOptions.maxPrice
        ? '${money(FilterOptions.maxPrice)}+'
        : money(_f.maxPrice);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(
          'Price Range',
          trailing: Text(
            '${money(_f.minPrice)} - $maxLabel',
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 13.5,
            ),
          ),
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppColors.primaryBlack,
            inactiveTrackColor: AppColors.border,
            thumbColor: AppColors.primaryBlack,
            overlayColor: AppColors.primaryBlack.withValues(alpha: 0.08),
            trackHeight: 3,
            valueIndicatorColor: AppColors.primaryBlack,
          ),
          child: RangeSlider(
            min: FilterOptions.minPrice.toDouble(),
            max: FilterOptions.maxPrice.toDouble(),
            divisions: (FilterOptions.maxPrice - FilterOptions.minPrice) ~/ 100,
            values: RangeValues(_f.minPrice.toDouble(), _f.maxPrice.toDouble()),
            labels: RangeLabels(money(_f.minPrice), maxLabel),
            onChanged: (v) => _update(
              _f.copyWith(minPrice: v.start.round(), maxPrice: v.end.round()),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                money(FilterOptions.minPrice),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.secondaryText,
                ),
              ),
              Text(
                money(FilterOptions.maxPrice),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
