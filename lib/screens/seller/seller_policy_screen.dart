import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../data/mock_seller.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/orders/order_flow_widgets.dart';

/// Full text of one seller policy (opened from Seller Details or Return
/// Request → View Return Policy).
class SellerPolicyScreen extends StatelessWidget {
  final SellerPolicyId policyId;
  const SellerPolicyScreen({super.key, required this.policyId});

  @override
  Widget build(BuildContext context) {
    final policy = sellerPolicy(policyId);
    final others = kSellerPolicies.where((p) => p.id != policyId);
    return NexstyloPageScaffold(
      header: HeaderIcons.searchBag,
      tab: null,
      children: [
        Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: AppColors.lightGrey,
                shape: BoxShape.circle,
              ),
              child: Icon(policy.icon, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    policy.title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    policy.summary,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Sold by ${kNexstyloSeller.name} · ${kNexstyloSeller.label}',
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.secondaryText,
          ),
        ),
        const SizedBox(height: 18),
        DetailsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < policy.sections.length; i++) ...[
                if (i > 0) const Divider(height: 28),
                Text(
                  policy.sections[i].$1,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  policy.sections[i].$2,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        const FlowSectionTitle('Other Policies'),
        for (final p in others)
          ActionRow(
            icon: p.icon,
            title: p.title,
            subtitle: p.summary,
            onTap: () => Navigator.pushReplacementNamed(
              context,
              AppRoutes.sellerPolicy,
              arguments: p.id,
            ),
          ),
        const SizedBox(height: 4),
        ToneCard.pink(
          icon: Icons.headset_mic_outlined,
          title: 'Questions about this policy?',
          body: 'Contact seller support for any product-related queries.',
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.pushNamed(context, AppRoutes.contactUs),
        ),
        const SizedBox(height: 8),
        const Text(
          'Demo policy text for the NEXSTYLO prototype.',
          style: TextStyle(fontSize: 11.5, color: AppColors.secondaryText),
        ),
      ],
    );
  }
}
