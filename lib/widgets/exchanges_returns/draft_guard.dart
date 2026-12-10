import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import '../../models/order_model.dart';
import '../../providers/exchange_return_provider.dart';
import '../common/empty_state_widget.dart';
import '../common/nexstylo_page_scaffold.dart';

/// Returns a fallback screen when there is no draft for [order] (e.g. after
/// it was submitted or the app restarted mid-flow), otherwise null.
Widget? missingDraftScreen(
  BuildContext context,
  ExchangeReturnProvider er,
  Order? order,
) {
  final draft = er.draft;
  if (order != null && draft != null && draft.orderId == order.id) {
    return null;
  }
  return NexstyloPageScaffold(
    header: HeaderIcons.searchBag,
    children: [
      const SizedBox(height: 60),
      EmptyStateWidget(
        icon: Icons.sync_problem_rounded,
        title: 'No request in progress',
        message:
            'Start an exchange or return from a delivered order in My Orders.',
        actionLabel: 'Go to My Orders',
        onAction: () => Navigator.popUntil(
          context,
          (r) => r.settings.name == AppRoutes.orders || r.isFirst,
        ),
      ),
    ],
  );
}
