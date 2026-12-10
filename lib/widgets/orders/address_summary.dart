import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/address_model.dart';
import '../common/details_card.dart';

/// Location pin + heading + recipient, address and phone, with an optional
/// Edit action. Used for delivery and pickup addresses.
class AddressSummary extends StatelessWidget {
  final String title;
  final Address address;
  final VoidCallback? onEdit;
  final bool showEdit;

  /// Put the heading above the pin row (Pickup Address layout) instead of
  /// beside the pin (Delivery Address layout).
  final bool headingAbove;

  const AddressSummary({
    super.key,
    required this.title,
    required this.address,
    this.onEdit,
    this.showEdit = false,
    this.headingAbove = false,
  });

  @override
  Widget build(BuildContext context) {
    final heading = Text(
      title,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    );
    final edit = showEdit
        ? TextLinkAction(label: 'Edit', onTap: onEdit)
        : const SizedBox.shrink();
    final body = Text(
      '${address.singleLine.replaceFirst(', ${address.pincode}', ' – ${address.pincode}')}\n${address.phone}',
      style: const TextStyle(
        fontSize: 13,
        height: 1.45,
        color: AppColors.secondaryText,
      ),
    );
    final name = Text(
      address.name,
      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
    );

    if (headingAbove) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: heading),
              edit,
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_rounded, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [name, const SizedBox(height: 2), body],
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 1),
          child: Icon(Icons.location_on_rounded, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: heading),
                  edit,
                ],
              ),
              const SizedBox(height: 4),
              name,
              const SizedBox(height: 2),
              body,
            ],
          ),
        ),
      ],
    );
  }
}
