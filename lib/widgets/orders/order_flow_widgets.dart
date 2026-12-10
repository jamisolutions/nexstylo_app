import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/mock_products.dart';
import '../../models/order_model.dart';
import '../common/details_card.dart';
import '../common/product_image.dart';

/// Shared building blocks for Cancel Order, Order Cancelled, Cancellation
/// Successful, Return Request and Payment Failed (references 23–28).

/// "Men | Black | M" for an ordered line (gender from the live catalogue).
String orderLineMeta(OrderItem item) {
  final gender = productById(item.productId)?.gender ?? '';
  return [if (gender.isNotEmpty) gender, item.color, item.size].join('  |  ');
}

/// Product card: image, name, variant line, price / MRP / discount and an
/// optional right-hand column (Qty, Order ID, dates …).
class OrderLineSummary extends StatelessWidget {
  final OrderItem item;
  final Widget? trailing;

  /// Show MRP and discount next to the price.
  final bool showMrp;

  /// Put MRP + discount on the right of the card instead (reference 25).
  final bool mrpOnRight;

  const OrderLineSummary({
    super.key,
    required this.item,
    this.trailing,
    this.showMrp = true,
    this.mrpOnRight = false,
  });

  @override
  Widget build(BuildContext context) {
    final discount = item.discountPercent;
    final mrp = showMrp && discount > 0;
    return DetailsCard(
      padding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, box) {
          // Narrow phones: the meta column moves under the product text so
          // the name and price keep their width.
          final narrow = box.maxWidth < 330;
          final meta = trailing;
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                orderLineMeta(item),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.secondaryText,
                ),
              ),
              const SizedBox(height: 6),
              if (mrp && mrpOnRight)
                Row(
                  children: [
                    _price(),
                    const Spacer(),
                    ..._mrp(
                      item,
                      discount,
                    ).expand((w) => [const SizedBox(width: 6), w]),
                  ],
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [_price(), if (mrp) ..._mrp(item, discount)],
                ),
              if (narrow && meta != null) ...[
                const SizedBox(height: 8),
                _StackedMeta(child: meta),
              ],
            ],
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: narrow ? 64 : 76,
                  height: narrow ? 72 : 84,
                  child: ProductImage(assetPath: item.image),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: details),
              if (!narrow && meta != null) ...[const SizedBox(width: 8), meta],
            ],
          );
        },
      ),
    );
  }

  Widget _price() => Text(
    CurrencyFormatter.fromPaise(item.priceP),
    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
  );

  static List<Widget> _mrp(OrderItem item, int discount) => [
    Text(
      CurrencyFormatter.fromPaise(item.mrpP),
      style: const TextStyle(
        fontSize: 12.5,
        color: AppColors.secondaryText,
        decoration: TextDecoration.lineThrough,
      ),
    ),
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.lightPink,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        '$discount% OFF',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.discountRed,
        ),
      ),
    ),
  ];
}

/// Small right-aligned grey/black text column used inside [OrderLineSummary].
/// Marks [SummaryMeta] as stacked under the product (narrow phones):
/// left-aligned, without spacer lines.
class _StackedMeta extends InheritedWidget {
  const _StackedMeta({required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_StackedMeta>() != null;

  @override
  bool updateShouldNotify(_StackedMeta oldWidget) => false;
}

class SummaryMeta extends StatelessWidget {
  final List<(String, bool)> lines; // (text, bold)
  const SummaryMeta(this.lines, {super.key});

  @override
  Widget build(BuildContext context) {
    final stacked = _StackedMeta.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: stacked ? double.infinity : 124),
      child: Column(
        crossAxisAlignment: stacked
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          for (final (text, bold) in lines)
            if (!stacked || text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: stacked
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  child: Text(
                    text,
                    textAlign: stacked ? TextAlign.left : TextAlign.right,
                    style: TextStyle(
                      fontSize: bold ? 13.5 : 12,
                      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                      color: bold
                          ? AppColors.primaryText
                          : AppColors.secondaryText,
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// Radio + icon + title + description; selected rows get a pink border and
/// background (references 27 and 28).
class IconReasonTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  const IconReasonTile({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        button: true,
        child: Material(
          color: selected ? AppColors.lightPink : AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(
              color: selected
                  ? AppColors.discountRed.withValues(alpha: 0.55)
                  : AppColors.border,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  PinkRadio(selected: selected),
                  const SizedBox(width: 16),
                  Icon(icon, size: 26, color: AppColors.primaryText),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          description,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ring radio with a dark-red dot when selected.
class PinkRadio extends StatelessWidget {
  final bool selected;
  final Color color;
  const PinkRadio({
    super.key,
    required this.selected,
    this.color = const Color(0xFF8B1A2B),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? color : AppColors.secondaryText,
          width: 1.4,
        ),
      ),
      child: selected
          ? DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            )
          : null,
    );
  }
}

/// "Tell us more (optional)" text area with a live x/200 counter.
class ReasonNoteField extends StatelessWidget {
  final TextEditingController controller;
  final int maxLength;
  final String hint;
  final String? errorText;

  const ReasonNoteField({
    super.key,
    required this.controller,
    this.maxLength = 200,
    this.hint = 'Tell us more (optional)',
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        minLines: 3,
        maxLines: 5,
        maxLength: maxLength,
        maxLengthEnforcement: MaxLengthEnforcement.enforced,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          errorText: errorText,
          counterText: '',
          suffixIconConstraints: const BoxConstraints(),
          suffixIcon: Padding(
            padding: const EdgeInsets.only(right: 14, top: 60),
            child: Text(
              '${value.text.characters.length}/$maxLength',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.secondaryText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Large round status illustration: pink ✕ or green ✓ with sparkles.
class StatusHero extends StatelessWidget {
  final bool success;
  const StatusHero({super.key, required this.success});

  static const _sparks = <(double, double, double)>[
    (-82, -44, 0.6),
    (-104, -6, 0.3),
    (-86, 32, -0.5),
    (82, -44, -0.6),
    (104, -6, -0.3),
    (86, 32, 0.5),
    (-50, -64, 1.0),
    (50, -64, -1.0),
  ];

  @override
  Widget build(BuildContext context) {
    final color = success ? AppColors.successGreen : AppColors.discountRed;
    final bg = success ? AppColors.lightGreen : AppColors.lightPink;
    return Semantics(
      label: success ? 'Success' : 'Failed',
      child: SizedBox(
        height: 132,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (success)
              for (final (dx, dy, angle) in _sparks)
                Transform.translate(
                  offset: Offset(dx, dy),
                  child: Transform.rotate(
                    angle: angle,
                    child: Container(
                      width: 12,
                      height: 3,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
            Container(
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
                border: Border.all(color: color.withValues(alpha: 0.2)),
              ),
              child: Icon(
                success ? Icons.check_rounded : Icons.close_rounded,
                size: 70,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Centered bold title + grey message under a [StatusHero].
class StatusTitle extends StatelessWidget {
  final String title;
  final String message;
  const StatusTitle({super.key, required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            title,
            style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14.5,
            height: 1.45,
            color: AppColors.secondaryText,
          ),
        ),
      ],
    );
  }
}

/// Order ID + placed date on the left, a "Cancelled" badge and the
/// cancellation time on the right (references 25 and 26).
class CancelledOrderMeta extends StatelessWidget {
  final Order order;

  /// Green badge (Cancellation Successful) or pink badge (Order Cancelled).
  final bool green;
  const CancelledOrderMeta({
    super.key,
    required this.order,
    this.green = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = green ? AppColors.successGreen : AppColors.discountRed;
    final bg = green ? AppColors.lightGreen : AppColors.lightPink;
    final cancelledAt = order.cancelledAt;
    return DetailsCard(
      color: AppColors.lightGrey.withValues(alpha: 0.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Order ID',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '#${order.id}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  DateFormatter.dateTime(order.placedAt),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  order.status.label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
              if (cancelledAt != null) ...[
                const SizedBox(height: 6),
                const Text(
                  'Cancelled on',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
                Text(
                  DateFormatter.dateTime(cancelledAt),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Tappable row with a leading icon, title, subtitle and chevron. [dark]
/// renders the black primary style (Payment Failed → Try Again).
class ActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool dark;
  final bool loading;

  /// Circular grey icon background without a card (What's Next list).
  final bool plain;

  const ActionRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.dark = false,
    this.loading = false,
    this.plain = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = dark ? AppColors.white : AppColors.primaryText;
    final sub = dark
        ? AppColors.white.withValues(alpha: 0.75)
        : AppColors.secondaryText;
    final leading = loading
        ? SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
          )
        : Icon(icon, size: 28, color: fg);
    return Padding(
      padding: EdgeInsets.only(bottom: plain ? 4 : 12),
      child: Material(
        color: plain
            ? Colors.transparent
            : dark
            ? AppColors.primaryBlack
            : AppColors.lightGrey.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: loading ? null : onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: plain ? 2 : 18,
              vertical: plain ? 6 : 16,
            ),
            child: Row(
              children: [
                if (plain)
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.lightGrey.withValues(alpha: 0.7),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 24),
                  )
                else
                  leading,
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: fg,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 13, color: sub),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft tinted card with an icon, coloured title and body text.
class ToneCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Color color;
  final Color background;
  final Color? bodyColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  const ToneCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
    required this.background,
    this.bodyColor,
    this.trailing,
    this.onTap,
  });

  const ToneCard.green({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.trailing,
    this.onTap,
  }) : color = AppColors.successGreen,
       background = AppColors.lightGreen,
       bodyColor = AppColors.successGreen;

  const ToneCard.pink({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.trailing,
    this.onTap,
  }) : color = const Color(0xFF9B1C2E),
       background = AppColors.lightPink,
       bodyColor = AppColors.secondaryText;

  const ToneCard.blue({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.trailing,
    this.onTap,
  }) : color = AppColors.infoBlue,
       background = AppColors.lightBlue,
       bodyColor = AppColors.primaryText;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      body,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: bodyColor ?? AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// Section title + optional grey subtitle.
class FlowSectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  const FlowSectionTitle(this.title, {super.key, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.secondaryText,
            ),
          ),
        ],
        const SizedBox(height: 12),
      ],
    );
  }
}

/// Refund card text for a cancelled order, based on its payment status.
/// A refund is only described as initiated when the order was paid.
(String title, String body) refundInfoFor(Order order) {
  switch (order.paymentStatus) {
    case PaymentStatus.paid:
      final amount = CurrencyFormatter.fromPaise(order.price.totalPayableP);
      final wallet = order.paymentLabel == 'Wallet';
      return (
        'Refund Information',
        wallet
            ? 'A refund of $amount has been credited to your Nexstylo '
                  'Wallet (demo).'
            : 'If you have already made a payment, the refund will be '
                  'processed within 3–5 business days to your original '
                  'payment method. Refund of $amount initiated to '
                  '${order.paymentLabel} (demo).',
      );
    case PaymentStatus.pending:
      return (
        'No Refund Needed',
        'This was a Cash on Delivery order — no payment was collected, so '
            'there is nothing to refund.',
      );
    case PaymentStatus.failed:
      return (
        'No Refund Needed',
        'Your payment for this order did not go through, so no amount was '
            'charged and no refund is needed.',
      );
  }
}
