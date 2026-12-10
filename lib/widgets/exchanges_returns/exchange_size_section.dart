import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/order_model.dart';
import '../../providers/exchange_return_provider.dart';
import '../common/app_dialogs.dart';
import '../common/details_card.dart';

/// "Select Exchange Size" with a size row per selected item. Sizes come from
/// the live product model; unavailable variants are disabled.
class ExchangeSizeSection extends StatelessWidget {
  final List<OrderItem> items;
  final Map<String, String> selectedSizes;
  final void Function(String lineKey, String size) onSelect;

  const ExchangeSizeSection({
    super.key,
    required this.items,
    required this.selectedSizes,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final er = context.watch<ExchangeReturnProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Select Exchange Size',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
            TextLinkAction(
              label: 'View Size Guide',
              onTap: () => AppDialogs.info(
                context,
                title: 'Size Guide',
                body:
                    'Chest (inches)\n'
                    'S  · 36–38\nM  · 38–40\nL  · 40–42\n'
                    'XL · 42–44\nXXL · 44–46\n\n'
                    'Waist (inches) for trousers equals the size number.\n'
                    'Between sizes? We recommend sizing up.',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          const Text(
            'Select an item above to choose its new size.',
            style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
          ),
        for (final item in items) ...[
          if (items.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${item.name} · currently ${item.size}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.secondaryText,
                ),
              ),
            ),
          if (er.remote && er.isLoadingSizes(item.lineKey))
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else if (er.sizesFor(item).isEmpty)
            Text(
              er.remote
                  ? (er.error ?? 'No other sizes are in stock right now.')
                  : 'No sizes available.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.secondaryText,
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final size in er.sizesFor(item))
                  _SizeButton(
                    label: size,
                    selected: selectedSizes[item.lineKey] == size,
                    enabled: er.sizeAvailable(item, size),
                    onTap: () => onSelect(item.lineKey, size),
                  ),
              ],
            ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _SizeButton extends StatelessWidget {
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _SizeButton({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: 'Size $label${enabled ? '' : ', unavailable'}',
      child: Material(
        color: selected
            ? AppColors.primaryBlack
            : enabled
            ? AppColors.white
            : AppColors.lightGrey,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: selected ? AppColors.primaryBlack : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(8),
          // Sized to content (min 56×40) — an aligned Container would
          // stretch to the full Wrap width.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 56, minHeight: 40),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? AppColors.white
                        : enabled
                        ? AppColors.primaryText
                        : AppColors.secondaryText,
                    decoration: enabled ? null : TextDecoration.lineThrough,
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
