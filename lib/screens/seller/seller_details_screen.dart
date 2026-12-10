import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../data/mock_seller.dart';
import '../../providers/seller_provider.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/orders/order_flow_widgets.dart';

/// Seller Details (reference 23.png).
class SellerDetailsScreen extends StatelessWidget {
  const SellerDetailsScreen({super.key});

  static const seller = kNexstyloSeller;

  @override
  Widget build(BuildContext context) {
    return NexstyloPageScaffold(
      header: HeaderIcons.searchBag,
      tab: null,
      children: [
        const ScreenHeading(
          title: 'Seller Details',
          subtitle: 'Know more about the seller, ratings and policies.',
        ),
        const SizedBox(height: 16),
        const _ProfileCard(),
        const SizedBox(height: 14),
        const ToneCard.green(
          icon: Icons.verified_user_rounded,
          title: 'Verified Seller',
          body:
              'This is an official Nexstylo brand store. You are buying '
              'genuine products.',
        ),
        const SizedBox(height: 14),
        _AboutCard(),
        const SizedBox(height: 22),
        const Text(
          'Seller Policies',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        DetailsCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < kSellerPolicies.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
                _PolicyRow(policy: kSellerPolicies[i]),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        ToneCard.pink(
          icon: Icons.headset_mic_outlined,
          title: 'Need Help?',
          body: 'Contact seller support for any product-related queries.',
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.pushNamed(context, AppRoutes.contactUs),
        ),
      ],
    );
  }
}

class SellerAvatar extends StatelessWidget {
  final double size;
  const SellerAvatar({super.key, this.size = 84});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.1),
      decoration: const BoxDecoration(
        color: AppColors.lightGrey,
        shape: BoxShape.circle,
      ),
      child: const FittedBox(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'NEXSTYLO',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
            Text(
              'Fashion Everyday',
              style: TextStyle(fontSize: 6.5, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context) {
    const s = SellerDetailsScreen.seller;
    final follow = context.watch<SellerProvider>();
    return DetailsCard(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      child: Column(
        children: [
          Row(
            children: [
              const SellerAvatar(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              s.name,
                              maxLines: 1,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.verified_rounded,
                          size: 18,
                          color: AppColors.infoBlue,
                          semanticLabel: 'Verified',
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.label,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(s.tagline, style: const TextStyle(fontSize: 12.5)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 38,
                width: follow.following ? 116 : 92,
                child: follow.following
                    ? OutlinedButton.icon(
                        onPressed: () => _toggle(context, follow),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const FittedBox(child: Text('Following')),
                      )
                    : ElevatedButton(
                        onPressed: () => _toggle(context, follow),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const FittedBox(child: Text('Follow')),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          IntrinsicHeight(
            child: Row(
              children: [
                _stat(
                  const Icon(
                    Icons.star_rounded,
                    color: AppColors.ratingYellow,
                    size: 20,
                  ),
                  s.rating.toStringAsFixed(1),
                  'Seller Rating\n(${s.ratingCount} reviews)',
                  inlineIcon: true,
                ),
                const VerticalDivider(width: 1),
                _stat(
                  const Icon(Icons.inventory_2_outlined, size: 24),
                  s.productsSold,
                  'Products Sold',
                ),
                const VerticalDivider(width: 1),
                _stat(
                  const Icon(Icons.schedule_rounded, size: 24),
                  s.experience,
                  'On Nexstylo',
                ),
                const VerticalDivider(width: 1),
                _stat(
                  const Icon(Icons.verified_user_outlined, size: 24),
                  s.authenticity,
                  'Authentic Products',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggle(BuildContext context, SellerProvider follow) async {
    final messenger = ScaffoldMessenger.of(context);
    await follow.toggleFollow();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            follow.following
                ? 'You are now following ${SellerDetailsScreen.seller.name}'
                : 'You unfollowed ${SellerDetailsScreen.seller.name}',
          ),
        ),
      );
  }

  Widget _stat(
    Widget icon,
    String value,
    String label, {
    bool inlineIcon = false,
  }) {
    final valueText = Text(
      value,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          children: [
            if (inlineIcon)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [icon, const SizedBox(width: 4), valueText],
              )
            else ...[
              icon,
              const SizedBox(height: 4),
              valueText,
            ],
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.secondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  static const _highlights = [
    (
      Icons.sell_outlined,
      'Trendy\nCollections',
      'Fresh drops every week across men, women and accessories.',
    ),
    (
      Icons.diamond_outlined,
      'Premium\nQuality',
      'Quality-checked fabrics and finishes on every item.',
    ),
    (
      Icons.local_shipping_outlined,
      'Pan India\nDelivery',
      'Delivering to 28,000+ pincodes, free above ₹999.',
    ),
    (
      Icons.headset_mic_outlined,
      'Dedicated\nCustomer Support',
      'Support available 9 AM – 9 PM, all days.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    const s = SellerDetailsScreen.seller;
    return DetailsCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            onTap: () => AppDialogs.info(
              context,
              title: 'About ${s.name}',
              body:
                  '${s.about}\n\n${s.label} · ${s.experience} on Nexstylo · '
                  '${s.productsSold} products sold · rated ${s.rating} by '
                  '${s.ratingCount} customers.',
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 10, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'About the Seller',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          kNexstyloSeller.about,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 14),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  for (var i = 0; i < _highlights.length; i++) ...[
                    if (i > 0) const VerticalDivider(width: 1),
                    Expanded(
                      child: InkWell(
                        onTap: () => AppDialogs.info(
                          context,
                          title: _highlights[i].$2.replaceAll('\n', ' '),
                          body: _highlights[i].$3,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            children: [
                              Icon(_highlights[i].$1, size: 26),
                              const SizedBox(height: 6),
                              Text(
                                _highlights[i].$2,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicyRow extends StatelessWidget {
  final SellerPolicy policy;
  const _PolicyRow({required this.policy});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.sellerPolicy,
        arguments: policy.id,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
        child: Row(
          children: [
            Icon(policy.icon, size: 30),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    policy.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    policy.summary,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}
