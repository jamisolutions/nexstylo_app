import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/routes/app_routes.dart';
import '../../core/routes/order_navigation.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/request_status_model.dart';
import '../../providers/exchange_return_provider.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/common/status_timelines.dart';
import '../../widgets/common/success_header.dart';
import '../../widgets/exchanges_returns/request_timeline.dart';
import 'request_not_found.dart';

/// Phase 2 · Screen 7 — Request Submitted Successfully
/// (reference 9.png, panel 4).
class ExchangeReturnSuccessScreen extends StatelessWidget {
  final String requestId;
  const ExchangeReturnSuccessScreen({super.key, required this.requestId});

  @override
  Widget build(BuildContext context) {
    final request = context.watch<ExchangeReturnProvider>().byId(requestId);
    if (request == null) return const RequestNotFoundScreen();

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBag,
      children: [
        const SuccessHeader(
          title: 'Return / Exchange\nRequest Submitted!',
          message: "We've received your request and will get back to you soon.",
        ),
        const SizedBox(height: 12),
        DetailsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LabeledValue(
                label: 'Request ID',
                value: '#${request.id}',
                trailing: CopyIdButton(value: request.id, label: 'Request ID'),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: LabeledValue(
                      label: 'Request Type',
                      value: request.type.label,
                    ),
                  ),
                  Expanded(
                    child: LabeledValue(
                      label: 'Requested On',
                      value: DateFormatter.dateTime(request.createdAt),
                      valueSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        VerticalStatusTimeline(
          entries: requestVerticalEntries(request),
          gap: 14,
        ),
        const SizedBox(height: 22),
        PrimaryButton(
          label: 'View Exchange/Return Status',
          onPressed: () => Navigator.pushReplacementNamed(
            context,
            AppRoutes.exchangeStatus,
            arguments: request.id,
          ),
        ),
        const SizedBox(height: 12),
        SecondaryButton(
          label: 'Continue Shopping',
          leadingIcon: Icons.shopping_bag_outlined,
          onPressed: () => OrderNavigation.continueShopping(context),
        ),
      ],
    );
  }
}
