import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/routes/order_navigation.dart';
import '../../providers/exchange_return_provider.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/exchanges_returns/request_summary_card.dart';

/// Phase 2 · Screen 11 — My Exchanges & Returns (reference 10.png, panel 4).
class MyExchangesReturnsScreen extends StatefulWidget {
  const MyExchangesReturnsScreen({super.key});

  @override
  State<MyExchangesReturnsScreen> createState() =>
      _MyExchangesReturnsScreenState();
}

class _MyExchangesReturnsScreenState extends State<MyExchangesReturnsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ExchangeReturnProvider>().refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final er = context.watch<ExchangeReturnProvider>();
    final visible = er.visibleRequests;

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBellBag,
      children: [
        const ScreenHeading(
          title: 'My Exchanges & Returns',
          subtitle: 'Track and manage all your exchange and return requests',
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            for (final f in RequestFilter.values) ...[
              Expanded(
                child: _FilterPill(
                  label: '${f.label} (${er.countFor(f)})',
                  selected: er.filter == f,
                  onTap: () => er.setFilter(f),
                ),
              ),
              if (f != RequestFilter.values.last) const SizedBox(width: 10),
            ],
          ],
        ),
        const SizedBox(height: 16),
        if (er.remote && er.loading && visible.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 60),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (visible.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: EmptyStateWidget(
              icon: Icons.sync_alt_rounded,
              title: er.filter == RequestFilter.all
                  ? 'No exchanges or returns yet'
                  : 'No ${er.filter.label.toLowerCase()} requests',
              message:
                  'Requests you raise from a delivered order will appear here.',
              actionLabel: 'Go to My Orders',
              onAction: () => Navigator.popUntil(
                context,
                (r) => r.settings.name == AppRoutes.orders || r.isFirst,
              ),
            ),
          )
        else
          for (final r in visible) ...[
            RequestSummaryCard(
              request: r,
              onTap: () => OrderNavigation.openRequest(context, r),
            ),
            const SizedBox(height: 14),
          ],
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primaryBlack : AppColors.lightGrey,
        borderRadius: BorderRadius.circular(100),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(100),
          child: SizedBox(
            height: 42,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.white : AppColors.primaryText,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
