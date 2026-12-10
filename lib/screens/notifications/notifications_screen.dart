import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/notification_model.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/common/count_chip_row.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/notifications/notification_widgets.dart';
import 'notification_navigation.dart';

/// Phase 3 · Screen 14 — Notifications (12.png). Local mock feed; unread
/// rows are light blue and opening one marks it read.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final n = context.watch<NotificationProvider>();
    final items = n.visible;

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBag,
      tab: null,
      body: ListView(
        padding: const EdgeInsets.only(top: 16, bottom: 24),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: ScreenHeading(
              title: 'Notifications',
              subtitle: 'Stay updated with your orders, offers and more.',
            ),
          ),
          const SizedBox(height: 16),
          CountChipRow<NotificationCategory?>(
            chips: [
              CountChip(null, 'All', n.countFor(null)),
              for (final c in NotificationCategory.values)
                CountChip(c, c.label, n.countFor(c)),
            ],
            selected: n.filter,
            onSelected: n.setFilter,
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: EmptyStateWidget(
                icon: Icons.notifications_off_outlined,
                title: 'No notifications',
                message: "You're all caught up. New updates will appear here.",
              ),
            ),
          for (var i = 0; i < items.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: NotificationTile(
                notification: items[i],
                unread: !n.isRead(items[i].id),
                timeLabel: DateFormatter.relative(n.timeOf(items[i])),
                onTap: () => NotificationNavigation.open(context, items[i]),
              ),
            ),
            if (i != items.length - 1)
              const Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: AppColors.border,
              ),
          ],
        ],
      ),
    );
  }
}
