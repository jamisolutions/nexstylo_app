import 'package:flutter/material.dart';
import '../../core/routes/app_routes.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';

/// Fallback when a request id cannot be resolved.
class RequestNotFoundScreen extends StatelessWidget {
  const RequestNotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return NexstyloPageScaffold(
      header: HeaderIcons.searchBellBag,
      children: [
        const SizedBox(height: 60),
        EmptyStateWidget(
          icon: Icons.search_off_rounded,
          title: 'Request not found',
          message: 'We could not find this exchange / return request.',
          actionLabel: 'View All Requests',
          onAction: () => Navigator.pushReplacementNamed(
            context,
            AppRoutes.myExchangesReturns,
          ),
        ),
      ],
    );
  }
}
