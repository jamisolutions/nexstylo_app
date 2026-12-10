import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../data/mock_size_guide.dart';
import '../../models/product_model.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/product_image.dart';

/// Which chart the Size Guide opens on, and the size to highlight.
@immutable
class SizeGuideArgs {
  final String gender; // Men / Women / Kids / Footwear
  final String category; // T-Shirts … or Men/Women/Kids for Footwear
  final String? highlightSize;

  /// The product's own size chart image (S3 key / URL) when the backend has
  /// one; shown instead of the demo tables.
  final String chartImage;

  const SizeGuideArgs({
    this.gender = 'Men',
    this.category = 'T-Shirts',
    this.highlightSize,
    this.chartImage = '',
  });

  /// Picks the closest chart for [p] (and highlights [size]).
  factory SizeGuideArgs.forProduct(Product p, {String? size}) {
    final base = _forProduct(p, size: size);
    return p.sizeChartImage.isEmpty
        ? base
        : SizeGuideArgs(
            gender: base.gender,
            category: base.category,
            highlightSize: size,
            chartImage: p.sizeChartImage,
          );
  }

  static SizeGuideArgs _forProduct(Product p, {String? size}) {
    final person = p.gender == 'Unisex' ? 'Men' : p.gender;
    if (p.type == 'Footwear') {
      return SizeGuideArgs(
        gender: 'Footwear',
        category: person,
        highlightSize: size,
      );
    }
    const map = {
      'T-shirts': 'T-Shirts',
      'Tops': 'T-Shirts',
      'Dresses': 'T-Shirts',
      'Shirts': 'Shirts',
      'Jeans': 'Jeans',
      'Trousers': 'Jeans',
      'Joggers': 'Joggers',
      'Tracksuits': 'Joggers',
      'Shorts': 'Shorts',
      'Jackets': 'Jackets',
    };
    return SizeGuideArgs(
      gender: person,
      category: map[p.type] ?? 'T-Shirts',
      highlightSize: size,
    );
  }
}

/// Screen 19 — Size Guide (reference 19.png).
class SizeGuideScreen extends StatefulWidget {
  final SizeGuideArgs args;
  const SizeGuideScreen({super.key, this.args = const SizeGuideArgs()});

  @override
  State<SizeGuideScreen> createState() => _SizeGuideScreenState();
}

class _SizeGuideScreenState extends State<SizeGuideScreen> {
  late String _gender = kSizeCharts.containsKey(widget.args.gender)
      ? widget.args.gender
      : 'Men';
  late String _category =
      kSizeCharts[_gender]!.containsKey(widget.args.category)
      ? widget.args.category
      : kSizeCharts[_gender]!.keys.first;
  bool _inch = false;

  SizeChart get _chart => kSizeCharts[_gender]![_category]!;

  void _setGender(String g) {
    if (g == _gender) return;
    setState(() {
      _gender = g;
      // Keep the same category when the new tab has it (e.g. Men → Women).
      if (!kSizeCharts[g]!.containsKey(_category)) {
        _category = kSizeCharts[g]!.keys.first;
      }
    });
  }

  /// The product's real size chart (backend `sizechart` image), zoomable.
  Widget _productChart(BuildContext context) {
    return Scaffold(
      appBar: NexstyloAppBar(showBack: true, showBag: true),
      bottomNavigationBar: NexstyloBottomNavigation.tabs(context),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          const Text(
            'Size Guide',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pinch to zoom the size chart for this product.',
            style: TextStyle(fontSize: 15, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 16),
          InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: ProductImage(
              assetPath: widget.args.chartImage,
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.args.chartImage.isNotEmpty) return _productChart(context);
    final chart = _chart;
    return Scaffold(
      appBar: NexstyloAppBar(
        showBack: true,
        showSearch: true,
        showBag: true,
        onSearch: () => Navigator.pushNamed(context, AppRoutes.search),
      ),
      bottomNavigationBar: NexstyloBottomNavigation.tabs(context),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.screenPadding,
          18,
          AppSizes.screenPadding,
          24,
        ),
        children: [
          const Text(
            'Size Guide',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Find your perfect fit with our easy size guide.',
            style: TextStyle(fontSize: 15, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final g in kSizeGuideGenders) ...[
                if (g != kSizeGuideGenders.first) const SizedBox(width: 8),
                Expanded(
                  child: _GenderTab(
                    label: g,
                    selected: g == _gender,
                    onTap: () => _setGender(g),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: kSizeGuideCategories[_gender]!.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final (label, icon) = kSizeGuideCategories[_gender]![i];
                return _CategoryTile(
                  label: label,
                  icon: icon,
                  selected: label == _category,
                  onTap: () => setState(() => _category = label),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          _ChartCard(
            chart: chart,
            inch: _inch,
            highlight:
                widget.args.gender == _gender &&
                    widget.args.category == _category
                ? widget.args.highlightSize
                : null,
            onUnit: (inch) => setState(() => _inch = inch),
          ),
          const SizedBox(height: 26),
          const Text(
            'How to Measure',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            chart.kind == ChartKind.footwear
                ? 'Measure your foot length and match it to the chart above.'
                : 'Use a measuring tape and follow the guide below for the '
                      'best fit.',
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 14),
          _MeasureSteps(steps: kMeasureSteps[chart.kind]!),
          const SizedBox(height: 22),
          _FitTip(text: kFitTips[chart.kind]!),
        ],
      ),
    );
  }
}

class _GenderTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _GenderTab({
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
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryBlack : AppColors.lightGrey,
            borderRadius: BorderRadius.circular(12),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: selected ? AppColors.white : AppColors.primaryText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _CategoryTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.discountRed : AppColors.primaryText;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 74,
          decoration: BoxDecoration(
            color: selected ? AppColors.lightPink : AppColors.lightGrey,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 26, color: fg),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, style: TextStyle(fontSize: 12.5, color: fg)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final SizeChart chart;
  final bool inch;
  final String? highlight;
  final ValueChanged<bool> onUnit;

  const _ChartCard({
    required this.chart,
    required this.inch,
    required this.highlight,
    required this.onUnit,
  });

  @override
  Widget build(BuildContext context) {
    final unit = inch ? 'in' : 'cm';
    const headStyle = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500);
    const cellStyle = TextStyle(fontSize: 13.5);
    Widget cell(String text, {TextStyle style = cellStyle}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 13),
      child: Text(text, textAlign: TextAlign.center, style: style),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  chart.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _UnitToggle(inch: inch, onChanged: onUnit),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: box.maxWidth),
                child: Table(
                  defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  border: TableBorder.all(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  children: [
                    TableRow(
                      decoration: const BoxDecoration(
                        color: AppColors.lightGrey,
                      ),
                      children: [
                        cell('Size', style: headStyle),
                        for (final c in chart.columns)
                          cell(
                            c.convertible ? '${c.label}\n($unit)' : c.label,
                            style: headStyle,
                          ),
                      ],
                    ),
                    for (final r in chart.rows)
                      TableRow(
                        decoration: BoxDecoration(
                          color: r.size == highlight
                              ? AppColors.lightPink
                              : AppColors.white,
                        ),
                        children: [
                          cell(
                            r.size,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          for (var i = 0; i < chart.columns.length; i++)
                            cell(
                              SizeChart.format(
                                r.cells[i],
                                chart.columns[i],
                                inch: inch,
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (highlight != null &&
              chart.rows.any((r) => r.size == highlight)) ...[
            const SizedBox(height: 8),
            Text(
              'Highlighted: your selected size ($highlight)',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.secondaryText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _UnitToggle extends StatelessWidget {
  final bool inch;
  final ValueChanged<bool> onChanged;
  const _UnitToggle({required this.inch, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget seg(String label, bool selected, bool value) => Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryBlack : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: selected ? AppColors.white : AppColors.primaryText,
            ),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.lightGrey,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [seg('CM', !inch, false), seg('INCH', inch, true)],
      ),
    );
  }
}

class _MeasureSteps extends StatelessWidget {
  final List<MeasureStep> steps;
  const _MeasureSteps({required this.steps});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        // Four across on phones; two across when very narrow.
        final cols = box.maxWidth < 300 ? 2 : 4;
        const gap = 8.0;
        final w = (box.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: 14,
          children: [
            for (final s in steps)
              SizedBox(
                width: w,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: AspectRatio(
                        aspectRatio: 0.95,
                        child: s.image != null
                            ? ProductImage(assetPath: s.image!)
                            : Container(
                                color: AppColors.lightGrey,
                                alignment: Alignment.center,
                                child: Icon(
                                  s.icon,
                                  size: 34,
                                  color: AppColors.discountRed,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      s.body,
                      style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FitTip extends StatelessWidget {
  final String text;
  const _FitTip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.lightPink,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lightbulb_outline_rounded,
            color: AppColors.discountRed,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Fit Tip',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.discountRed,
                  ),
                ),
                const SizedBox(height: 4),
                Text(text, style: const TextStyle(fontSize: 13.5, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
