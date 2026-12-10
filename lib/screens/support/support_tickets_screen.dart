import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../providers/support_provider.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/common/details_card.dart';

/// "My Support Tickets": every ticket the customer raised, newest first.
/// Opening one shows the chat with the support team.
class SupportTicketsScreen extends StatefulWidget {
  const SupportTicketsScreen({super.key});

  @override
  State<SupportTicketsScreen> createState() => _SupportTicketsScreenState();
}

class _SupportTicketsScreenState extends State<SupportTicketsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SupportProvider>().load();
    });
  }

  static Color statusColor(String s) => switch (s) {
    'resolved' => AppColors.successGreen,
    'closed' => AppColors.secondaryText,
    'pending' => AppColors.membershipGold,
    _ => AppColors.discountRed,
  };

  String _date(DateTime? d) => d == null
      ? ''
      : '${d.day.toString().padLeft(2, '0')}/'
            '${d.month.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<SupportProvider>();
    return NexstyloPageScaffold(
      header: HeaderIcons.bag,
      tab: NavTab.profile,
      children: [
        const ScreenHeading(
          title: 'My Support Tickets',
          subtitle: 'Chat with our support team',
        ),
        const SizedBox(height: 10),
        PrimaryButton(
          label: 'New Ticket',
          onPressed: () => Navigator.pushNamed(context, AppRoutes.contactUs),
        ),
        const SizedBox(height: 12),
        if (sp.loading && sp.tickets.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (sp.error != null && sp.tickets.isEmpty)
          Column(
            children: [
              Text(
                sp.error!,
                style: const TextStyle(color: AppColors.discountRed),
              ),
              TextButton(onPressed: sp.load, child: const Text('Retry')),
            ],
          )
        else if (sp.tickets.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Text(
              'You have not raised any tickets yet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryText),
            ),
          )
        else
          for (final t in sp.tickets)
            InkWell(
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.supportThread,
                arguments: t.id,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '#${t.ticketNo} · ${t.topicLabel}',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            t.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.secondaryText,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _date(t.createdAt),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor(t.status).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        t.statusLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: statusColor(t.status),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        if (sp.hasMore)
          TextButton(
            onPressed: sp.loading ? null : sp.loadMore,
            child: Text(sp.loading ? 'Loading…' : 'Load more'),
          ),
      ],
    );
  }
}
