import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../models/order_model.dart';
import '../../models/request_status_model.dart';
import '../../providers/exchange_return_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';
import '../../widgets/exchanges_returns/draft_guard.dart';
import '../../widgets/exchanges_returns/exchange_return_stepper.dart';
import '../../widgets/exchanges_returns/exchange_size_section.dart';
import '../../widgets/exchanges_returns/photo_attachment_picker.dart';
import '../../widgets/exchanges_returns/request_summary_card.dart';
import '../../widgets/exchanges_returns/resolution_selector.dart';
import 'exchange_return_select_screen.dart' show showStepError;

/// Phase 2 · Screen 5 — Return / Exchange Details
/// (reference 9.png, panel 2). Step 3 of 4.
class ExchangeReturnDetailsScreen extends StatefulWidget {
  final String orderId;
  const ExchangeReturnDetailsScreen({super.key, required this.orderId});

  @override
  State<ExchangeReturnDetailsScreen> createState() =>
      _ExchangeReturnDetailsScreenState();
}

class _ExchangeReturnDetailsScreenState
    extends State<ExchangeReturnDetailsScreen> {
  late final TextEditingController _details;
  bool _showSizes = false;
  bool _showDetailsError = false;

  @override
  void initState() {
    super.initState();
    _details = TextEditingController(
      text: context.read<ExchangeReturnProvider>().draft?.details ?? '',
    );
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final order = context.watch<OrderProvider>().byId(widget.orderId);
    final er = context.watch<ExchangeReturnProvider>();
    final missing = missingDraftScreen(context, er, order);
    if (missing != null) return missing;

    final draft = er.draft!;
    final items = er.selectedItems(order!);
    final needsExplanation = draft.needsExplanation;
    final sizesMissing =
        draft.type == RequestType.exchange &&
        items.any((i) => !draft.sizes.containsKey(i.lineKey));

    return NexstyloPageScaffold(
      header: HeaderIcons.searchBag,
      bottom: PrimaryButton(
        label: 'Continue',
        onPressed: () => _continue(order),
      ),
      children: [
        const ScreenHeading(
          title: 'Exchange / Return',
          subtitle: 'Provide more details',
        ),
        const SizedBox(height: 18),
        const ExchangeReturnStepper(currentStep: 2),
        const SizedBox(height: 20),
        DetailsCard(
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                RequestProductTile(
                  item: items[i],
                  quantity: draft.quantities[items[i].lineKey] ?? 1,
                ),
                if (i != items.length - 1) const Divider(height: 24),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Additional Details',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(
            text: 'Please tell us more ',
            children: [
              TextSpan(
                text: needsExplanation ? '(required)' : '(optional)',
                style: TextStyle(
                  color: needsExplanation
                      ? AppColors.discountRed
                      : AppColors.secondaryText,
                ),
              ),
            ],
          ),
          style: const TextStyle(fontSize: 13, color: AppColors.primaryText),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _details,
          minLines: 3,
          maxLines: 5,
          maxLength: ReturnPolicy.maxDetailsLength,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (v) {
            er.setDetails(v);
            if (_showDetailsError && v.trim().isNotEmpty) {
              setState(() => _showDetailsError = false);
            }
          },
          decoration: InputDecoration(
            hintText: 'Please tell us more (optional).',
            errorText: _showDetailsError
                ? 'Please explain the reason for your request'
                : null,
          ),
          buildCounter:
              (_, {required currentLength, required isFocused, maxLength}) =>
                  Text(
                    '$currentLength/$maxLength',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Add Photos (Optional)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        PhotoAttachmentPicker(
          photos: List.of(draft.photos),
          onAdd: er.addPhotos,
          onRemove: er.removePhoto,
        ),
        const SizedBox(height: 20),
        const Text(
          'Preferred Resolution',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        ResolutionSelector(
          horizontal: false,
          value: draft.type,
          onChanged: (t) {
            er.setType(t);
            if (t == RequestType.exchange &&
                items.any((i) => !draft.sizes.containsKey(i.lineKey))) {
              setState(() => _showSizes = true);
            }
          },
        ),
        if (draft.type == RequestType.exchange &&
            (_showSizes || sizesMissing)) ...[
          const SizedBox(height: 16),
          ExchangeSizeSection(
            items: items,
            selectedSizes: draft.sizes,
            onSelect: er.setReplacementSize,
          ),
        ],
      ],
    );
  }

  void _continue(Order order) {
    final er = context.read<ExchangeReturnProvider>();
    er.setDetails(_details.text);
    final detailsError = er.validateDetails();
    if (detailsError != null) {
      setState(() => _showDetailsError = true);
      showStepError(context, detailsError);
      return;
    }
    final error = er.validateSelection(order) ?? er.validateReasons(order);
    if (error != null) {
      if (er.draft?.type == RequestType.exchange) {
        setState(() => _showSizes = true);
      }
      showStepError(context, error);
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.pushNamed(context, AppRoutes.exchangeReview, arguments: order.id);
  }
}
