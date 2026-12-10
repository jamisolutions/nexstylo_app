import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/combo_models.dart';
import '../../providers/combo_provider.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/common/product_image.dart';

/// One combo: pick a size for every unit, then add it to the bag.
class ComboDetailsScreen extends StatefulWidget {
  final String comboId;
  const ComboDetailsScreen({super.key, required this.comboId});

  @override
  State<ComboDetailsScreen> createState() => _ComboDetailsScreenState();
}

class _ComboDetailsScreenState extends State<ComboDetailsScreen> {
  Combo? _combo;
  bool _loading = true;
  bool _adding = false;

  /// Chosen size per unit: `productId#unitIndex` -> size.
  final Map<String, String> _sizes = {};

  @override
  void initState() {
    super.initState();
    _combo = context.read<ComboProvider>().comboById(widget.comboId);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final c = await context.read<ComboProvider>().loadCombo(widget.comboId);
    if (!mounted) return;
    setState(() {
      _combo = c ?? _combo;
      _loading = false;
    });
  }

  String _key(ComboItem item, int unit) => '${item.productId}#$unit';

  bool get _complete {
    final c = _combo;
    if (c == null) return false;
    for (final item in c.items) {
      for (var u = 0; u < item.quantity; u++) {
        if (!_sizes.containsKey(_key(item, u))) return false;
      }
    }
    return true;
  }

  Future<void> _add() async {
    final c = _combo!;
    final picks = <ComboPick>[
      for (final item in c.items)
        for (var u = 0; u < item.quantity; u++)
          ComboPick(item.productId, _sizes[_key(item, u)]!),
    ];
    setState(() => _adding = true);
    final error = await context.read<ComboProvider>().addToCart(c, picks);
    if (!mounted) return;
    setState(() => _adding = false);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Combo added to your bag'),
        action: SnackBarAction(
          label: 'View Bag',
          onPressed: () => Navigator.pushNamed(context, AppRoutes.cart),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _combo;
    if (c == null) {
      return Scaffold(
        appBar: const NexstyloAppBar(showBack: true),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : const EmptyStateWidget(
                icon: Icons.local_offer_outlined,
                title: 'Combo unavailable',
                message: 'This offer has ended or is no longer available.',
              ),
      );
    }
    return Scaffold(
      appBar: const NexstyloAppBar(showBack: true, showBag: true),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.screenPadding),
          child: PrimaryButton(
            label: _complete
                ? 'Add Combo to Bag  ·  ${CurrencyFormatter.fromPaise(c.priceP)}'
                : 'Select a size for every item',
            loading: _adding,
            onPressed: !c.isLive || !c.inStock || !_complete || _adding
                ? null
                : _add,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              child: ProductImage(assetPath: c.image),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            c.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                CurrencyFormatter.fromPaise(c.priceP),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                CurrencyFormatter.fromPaise(c.listTotalP),
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                c.offerLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.successGreen,
                ),
              ),
            ],
          ),
          if (c.endsAt != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Offer ends ${DateFormatter.fullDate(c.endsAt!)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.secondaryText,
                ),
              ),
            ),
          if (c.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(c.description, style: const TextStyle(height: 1.4)),
          ],
          const SizedBox(height: 18),
          for (final item in c.items) ...[
            _ItemPicker(
              item: item,
              selected: [
                for (var u = 0; u < item.quantity; u++) _sizes[_key(item, u)],
              ],
              onPick: (unit, size) =>
                  setState(() => _sizes[_key(item, unit)] = size),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}

class _ItemPicker extends StatelessWidget {
  final ComboItem item;
  final List<String?> selected;
  final void Function(int unit, String size) onPick;
  const _ItemPicker({
    required this.item,
    required this.selected,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 56,
                height: 70,
                child: ProductImage(assetPath: item.image),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${item.quantity > 1 ? '${item.quantity}× ' : ''}${item.name}',
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        for (var u = 0; u < item.quantity; u++) ...[
          const SizedBox(height: 8),
          if (item.quantity > 1)
            Text(
              'Item ${u + 1}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.secondaryText,
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (item.sizes.isEmpty)
                const Text(
                  'Out of stock',
                  style: TextStyle(color: AppColors.discountRed),
                ),
              for (final size in item.sizes.keys)
                ChoiceChip(
                  label: Text(size),
                  selected: selected[u] == size,
                  onSelected: (_) => onPick(u, size),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
