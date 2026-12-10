import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_nav.dart';
import '../../core/routes/app_routes.dart';
import '../../data/mock_support_articles.dart';
import '../../models/support_article_model.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/support/support_widgets.dart';

class _Category {
  final SupportTopic topic;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool purple;
  const _Category(
    this.topic,
    this.icon,
    this.title,
    this.subtitle, {
    this.purple = false,
  });
}

const _categories = [
  _Category(
    SupportTopic.trackOrder,
    Icons.local_shipping_outlined,
    'Track My Order',
    'Get real-time updates',
  ),
  _Category(
    SupportTopic.returnsRefunds,
    Icons.assignment_return_outlined,
    'Returns & Refunds',
    'Easy returns within 7 days',
  ),
  _Category(
    SupportTopic.payments,
    Icons.credit_card_outlined,
    'Payment Issues',
    'UPI, Cards, Wallet & more',
  ),
  _Category(
    SupportTopic.account,
    Icons.person_outline_rounded,
    'Account & Profile',
    'Manage your account',
  ),
  _Category(
    SupportTopic.coupons,
    Icons.local_offer_outlined,
    'Coupons & Offers',
    'Find the best deals',
    purple: true,
  ),
  _Category(
    SupportTopic.productInfo,
    Icons.checkroom_outlined,
    'Product Information',
    'Sizes, fabric, care & more',
  ),
  _Category(
    SupportTopic.appSupport,
    Icons.phone_iphone_rounded,
    'App Support',
    'Technical help & troubleshooting',
    purple: true,
  ),
  _Category(
    SupportTopic.faqs,
    Icons.help_outline_rounded,
    'FAQs',
    'Browse common questions',
  ),
];

/// Phase 3 · Screen 6 — Help & Support (11.png, top row, panel 6).
/// Searches local demo articles; categories open existing screens or
/// article sheets; Chat Now opens the simulated support chat.
class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openCategory(_Category c) {
    switch (c.topic) {
      case SupportTopic.trackOrder:
        Navigator.pushNamed(context, AppRoutes.orders);
      case SupportTopic.returnsRefunds:
        Navigator.pushNamed(context, AppRoutes.myExchangesReturns);
      case SupportTopic.account:
        AppNav.openTab(context, AppRoutes.profile);
      case SupportTopic.coupons:
        Navigator.pushNamed(context, AppRoutes.myCoupons);
      case SupportTopic.payments:
      case SupportTopic.productInfo:
      case SupportTopic.appSupport:
      case SupportTopic.faqs:
        showArticlesSheet(
          context,
          title: c.title,
          articles: articlesFor(c.topic),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final results = _query.trim().isEmpty
        ? const <SupportArticle>[]
        : kSupportArticles.where((a) => a.matches(_query)).toList();

    return NexstyloPageScaffold(
      header: HeaderIcons.bag,
      tab: NavTab.profile,
      children: [
        const ScreenHeading(
          title: 'Help & Support',
          subtitle: 'How can we help you?',
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _search,
          onChanged: (v) => setState(() => _query = v),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search for help articles...',
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() {
                      _search.clear();
                      _query = '';
                    }),
                  ),
            filled: true,
            fillColor: AppColors.lightGrey,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (_query.trim().isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              '${results.length} article${results.length == 1 ? '' : 's'} '
              'found',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.secondaryText,
              ),
            ),
          ),
          for (final a in results) ArticleTile(article: a),
          if (results.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'No articles match your search. Try "refund", "coupon" or '
                '"track", or chat with us below.',
                style: TextStyle(color: AppColors.secondaryText, height: 1.4),
              ),
            ),
          const Divider(height: 24, color: AppColors.border),
        ] else
          for (final c in _categories)
            SupportCategoryTile(
              icon: c.icon,
              color: c.purple ? AppColors.walletPurple : AppColors.infoBlue,
              tint: c.purple ? AppColors.lightPurple : AppColors.lightBlue,
              title: c.title,
              subtitle: c.subtitle,
              onTap: () => _openCategory(c),
            ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.lightGrey,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              const Row(
                children: [
                  Icon(Icons.support_agent_rounded, size: 26),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Still need help?',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Chat with our support team (demo assistant)',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              PrimaryButton(
                label: 'Chat Now',
                onPressed: () => showSupportChat(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
