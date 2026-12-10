import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/exchange_return_model.dart';
import '../../models/order_model.dart';
import '../../models/request_item_model.dart';
import '../../models/request_status_model.dart';
import '../common/details_card.dart';
import '../common/product_image.dart';
import 'request_status_badge.dart';

/// Renders [text], drawing each "→" as an arrow icon (the glyph is missing
/// from some fonts).
Widget arrowText(String text, TextStyle style, {int? maxLines}) {
  final parts = text.split('→');
  return Text.rich(
    TextSpan(
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          TextSpan(text: parts[i]),
          if (i != parts.length - 1)
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Icon(
                Icons.arrow_forward_rounded,
                size: (style.fontSize ?? 13) + 1,
                color: style.color,
              ),
            ),
        ],
      ],
    ),
    style: style,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
  );
}

/// Product thumbnail with name, "Colour | Size | Price" and quantity — the
/// compact product summary used across the exchange / return screens.
class RequestProductTile extends StatelessWidget {
  final OrderItem item;
  final int quantity;
  final ReplacementVariant? replacement;

  /// Show the replacement inline ("Beige | M → L (Exchange)").
  final bool showReplacementInline;

  /// Override the product shown (e.g. the replacement on Exchange Completed).
  final String? colorOverride;
  final String? sizeOverride;
  final double thumb;

  const RequestProductTile({
    super.key,
    required this.item,
    required this.quantity,
    this.replacement,
    this.showReplacementInline = false,
    this.colorOverride,
    this.sizeOverride,
    this.thumb = 72,
  });

  factory RequestProductTile.fromRequestItem(
    RequestItem r, {
    bool showReplacementInline = false,
  }) => RequestProductTile(
    item: r.item,
    quantity: r.quantity,
    replacement: r.replacement,
    showReplacementInline: showReplacementInline,
  );

  @override
  Widget build(BuildContext context) {
    final color = colorOverride ?? item.color;
    final size = sizeOverride ?? item.size;
    String variant;
    if (showReplacementInline && replacement != null) {
      final colorPart = replacement!.color == item.color
          ? color
          : '$color → ${replacement!.color}';
      variant = '$colorPart  |  $size → ${replacement!.size} (Exchange)';
    } else {
      variant =
          '$color  |  $size  |  ${CurrencyFormatter.fromPaise(item.priceP)}';
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: thumb,
            height: thumb,
            color: AppColors.lightGrey,
            child: ProductImage(assetPath: item.image),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                item.name,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              arrowText(
                variant,
                const TextStyle(fontSize: 13, color: AppColors.secondaryText),
              ),
              const SizedBox(height: 4),
              Text(
                'Qty: $quantity',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A history card on "My Exchanges & Returns".
class RequestSummaryCard extends StatelessWidget {
  final ExchangeReturnRequest request;
  final VoidCallback onTap;

  const RequestSummaryCard({
    super.key,
    required this.request,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final visual = RequestStatusVisual.of(request.status);
    final first = request.primaryItem;
    final more = request.items.length - 1;

    String variant;
    final rep = first.replacement;
    if (rep != null) {
      variant = rep.color != first.item.color
          ? '${first.item.color} → ${rep.color}  |  ${rep.size}'
          : '${first.item.color}  |  ${first.item.size} → ${rep.size}';
    } else {
      variant = '${first.item.color}  |  ${first.item.size}';
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: DetailsCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 78,
                height: 96,
                color: AppColors.lightGrey,
                child: ProductImage(assetPath: first.item.image),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(visual.icon, size: 20, color: visual.color),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          request.status.headingFor(request.type),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: visual.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    more > 0
                        ? '${first.item.name} +$more more'
                        : first.item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: arrowText(
                      variant,
                      const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.secondaryText,
                      ),
                      maxLines: 1,
                    ),
                  ),
                  _grey('Request ID: #${request.id}'),
                  _grey(requestStatusDateLine(request)),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.secondaryText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _grey(String text) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
    ),
  );
}

/// Label/value row with an optional Edit link (Review & Submit details).
class RequestDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onEdit;

  const RequestDetailRow({
    super.key,
    required this.label,
    required this.value,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryText,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
          ),
          if (onEdit != null) ...[
            const SizedBox(width: 8),
            Transform.translate(
              offset: const Offset(0, -4),
              child: TextLinkAction(label: 'Edit', onTap: onEdit),
            ),
          ],
        ],
      ),
    );
  }
}

/// Title for request-type dependent copy.
String requestTypeTitle(RequestType t) =>
    t == RequestType.exchange ? 'Exchange Request' : 'Return Request';
