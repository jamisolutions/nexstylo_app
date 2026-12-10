import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/combo_models.dart';
import '../../providers/combo_provider.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/product_image.dart';

/// Live combo offers (`GET combos`).
class CombosScreen extends StatefulWidget {
  const CombosScreen({super.key});

  @override
  State<CombosScreen> createState() => _CombosScreenState();
}

class _CombosScreenState extends State<CombosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<ComboProvider>().loadCombos(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ComboProvider>();
    return Scaffold(
      appBar: const NexstyloAppBar(showBack: true, showBag: true),
      body: SafeArea(
        top: false,
        child: p.loading && !p.loaded
            ? const Center(child: CircularProgressIndicator())
            : p.error != null && !p.loaded
            ? EmptyStateWidget(
                icon: Icons.cloud_off_rounded,
                title: 'Could not load combos',
                message: p.error!,
                actionLabel: 'Retry',
                onAction: p.loadCombos,
              )
            : p.combos.isEmpty
            ? const EmptyStateWidget(
                icon: Icons.local_offer_outlined,
                title: 'No combo offers right now',
                message: 'Check back soon for bundle deals.',
              )
            : RefreshIndicator(
                onRefresh: p.loadCombos,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSizes.screenPadding),
                  itemCount: p.combos.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 16),
                  itemBuilder: (_, i) => i == 0
                      ? const Text(
                          'Combo Offers',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : _ComboCard(combo: p.combos[i - 1]),
                ),
              ),
      ),
    );
  }
}

class _ComboCard extends StatelessWidget {
  final Combo combo;
  const _ComboCard({required this.combo});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.comboDetails,
        arguments: combo.id,
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ProductImage(assetPath: combo.image),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    combo.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    combo.items
                        .map((i) => '${i.quantity}× ${i.name}')
                        .join(' + '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        CurrencyFormatter.fromPaise(combo.priceP),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        CurrencyFormatter.fromPaise(combo.listTotalP),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.secondaryText,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        combo.offerLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.successGreen,
                        ),
                      ),
                    ],
                  ),
                  if (!combo.inStock)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Currently out of stock',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.discountRed,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
