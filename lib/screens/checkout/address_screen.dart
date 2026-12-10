import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/address_model.dart';
import '../../providers/checkout_provider.dart';
import '../../widgets/checkout/address_card.dart';
import '../../widgets/common/information_banner.dart';
import '../../widgets/common/primary_button.dart';
import 'widgets/address_form_sheet.dart';
import 'widgets/checkout_scaffold.dart';

/// Checkout Step 1 — Delivery Address (reference 5.png, panel 1).
class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key});

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  final TextEditingController _instructions = TextEditingController();

  @override
  void initState() {
    super.initState();
    _instructions.text = context.read<CheckoutProvider>().deliveryInstructions;
  }

  @override
  void dispose() {
    _instructions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutProvider>();
    final window = DateFormatter.estimate();

    return CheckoutScaffold(
      step: 0,
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.screenPadding),
        children: [
          const Text(
            'Delivery Address',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Where would you like to receive your order?',
            style: TextStyle(fontSize: 13.5, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 16),
          ...checkout.addresses.map(
            (a) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AddressCard(
                address: a,
                selected: checkout.selectedAddressId == a.id,
                onSelect: () => checkout.selectAddress(a.id),
                onEdit: () => _editAddress(context, a),
              ),
            ),
          ),
          _addNewAddressButton(context, checkout),
          const SizedBox(height: 20),
          const Text(
            'Delivery Instructions (Optional)',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _instructions,
            maxLines: 2,
            decoration: const InputDecoration(
              hintText: 'e.g. Leave at doorstep, call before delivery',
            ),
            onChanged: checkout.setDeliveryInstructions,
          ),
          const SizedBox(height: 18),
          InformationBanner(
            icon: Icons.local_shipping_outlined,
            tone: BannerTone.pink,
            iconColor: AppColors.discountRed,
            title: 'Estimated Delivery',
            subtitle:
                '${window.range}\nWe\'ll notify you once your order is shipped.',
            trailing: const Text(
              'Free',
              style: TextStyle(
                color: AppColors.successGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Continue to Payment',
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: () {
              if (checkout.selectedAddress == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please select a delivery address'),
                  ),
                );
                return;
              }
              checkout.goToStep(1);
              Navigator.pushNamed(context, AppRoutes.checkoutPayment);
            },
          ),
          const SizedBox(height: 16),
          const _SecureFooter(),
        ],
      ),
    );
  }

  Widget _addNewAddressButton(BuildContext context, CheckoutProvider checkout) {
    return GestureDetector(
      onTap: () => _addAddress(context),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.add_circle_outline_rounded, size: 20),
            SizedBox(width: 8),
            Text(
              'Add New Address',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addAddress(BuildContext context) async {
    final address = await showAddressFormSheet(context);
    if (address != null && context.mounted) {
      final checkout = context.read<CheckoutProvider>();
      if (!checkout.remote) checkout.addAddress(address);
    }
  }

  Future<void> _editAddress(BuildContext context, Address a) async {
    final updated = await showAddressFormSheet(context, initial: a);
    if (updated == null || !context.mounted) return;
    final checkout = context.read<CheckoutProvider>();
    if (!checkout.remote) checkout.updateAddress(updated);
  }
}

class _SecureFooter extends StatelessWidget {
  const _SecureFooter();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Icon(Icons.verified_user_outlined, size: 20),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '100% SECURE CHECKOUT',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                'Your information is safe with us',
                style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
