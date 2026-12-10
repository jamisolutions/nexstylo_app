import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../models/order_model.dart';
import '../../models/request_status_model.dart';
import '../../providers/exchange_return_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/information_banner.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/exchanges_returns/draft_guard.dart';
import '../../widgets/exchanges_returns/exchange_return_stepper.dart';
import '../../widgets/exchanges_returns/reason_selection_tile.dart';
import '../../widgets/exchanges_returns/request_summary_card.dart';
import 'exchange_return_select_screen.dart' show showStepError;

/// Phase 2 · Screen 4 — Reason for Return / Exchange
/// (reference 9.png, panel 1). Step 2 of 4. Each selected item keeps its
/// own reason.
class ExchangeReturnReasonScreen extends StatefulWidget {
  final String orderId;
  const ExchangeReturnReasonScreen({super.key, required this.orderId});

  @override
  State<ExchangeReturnReasonScreen> createState() =>
      _ExchangeReturnReasonScreenState();
}

class _ExchangeReturnReasonScreenState
    extends State<ExchangeReturnReasonScreen> {
  String? _activeKey;

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().byId(widget.orderId);
    final er = context.watch<ExchangeReturnProvider>();
    final missing = missingDraftScreen(context, er, order);
    if (missing != null) return missing;

    final draft = er.draft!;
    final items = er.selectedItems(order!);
    if (items.isEmpty) return missingDraftScreen(context, er, null)!;
    final active = items.firstWhere(
      (i) => i.lineKey == _activeKey,
      orElse: () => items.first,
    );
    final selectedReason = draft.reasons[active.lineKey];

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBag,
      bottom: PrimaryButton(
        label: 'Continue',
        onPressed: () => _continue(order, items),
      ),
      children: [
        const ScreenHeading(
          title: 'Exchange / Return',
          subtitle: 'Tell us the reason for your request',
        ),
        const SizedBox(height: 18),
        const ExchangeReturnStepper(currentStep: 1),
        const SizedBox(height: 20),
        if (items.length > 1) ...[
          _itemSwitcher(items, active, draft),
          const SizedBox(height: 12),
        ],
        DetailsCard(
          child: RequestProductTile(
            item: active,
            quantity: draft.quantities[active.lineKey] ?? 1,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Why do you want to return or exchange?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        for (final reason in ReturnReason.values) ...[
          RequestReasonTile(
            label: reason.label,
            selected: selectedReason == reason,
            onTap: () => er.setReason(active.lineKey, reason),
          ),
          const SizedBox(height: 2),
        ],
        const SizedBox(height: 14),
        const InformationBanner(
          icon: Icons.verified_user_rounded,
          title: 'No worries!',
          subtitle:
              'You can exchange or return within ${ReturnPolicy.windowDays} '
              'days of delivery. T&C apply.',
        ),
      ],
    );
  }

  Widget _itemSwitcher(
    List<OrderItem> items,
    OrderItem active,
    ExchangeReturnDraft draft,
  ) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final item = items[i];
          final isActive = item.lineKey == active.lineKey;
          final done = draft.reasons.containsKey(item.lineKey);
          return ChoiceChip(
            selected: isActive,
            showCheckmark: false,
            onSelected: (_) => setState(() => _activeKey = item.lineKey),
            selectedColor: AppColors.primaryBlack,
            backgroundColor: AppColors.lightGrey,
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(100),
            ),
            avatar: done
                ? Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: isActive ? AppColors.white : AppColors.successGreen,
                  )
                : null,
            label: Text(
              item.name,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isActive ? AppColors.white : AppColors.primaryText,
              ),
            ),
          );
        },
      ),
    );
  }

  void _continue(Order order, List<OrderItem> items) {
    final er = context.read<ExchangeReturnProvider>();
    final error = er.validateReasons(order);
    if (error != null) {
      // Jump to the first item still missing a reason.
      final missing = items.firstWhere(
        (i) => !er.draft!.reasons.containsKey(i.lineKey),
        orElse: () => items.first,
      );
      setState(() => _activeKey = missing.lineKey);
      showStepError(context, error);
      return;
    }
    Navigator.pushNamed(
      context,
      AppRoutes.exchangeDetails,
      arguments: order.id,
    );
  }
}
