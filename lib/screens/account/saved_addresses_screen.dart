import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../models/address_model.dart';
import '../../providers/checkout_provider.dart';
import '../../widgets/account/saved_address_tile.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/details_card.dart';
import '../../widgets/common/information_banner.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../checkout/widgets/address_form_sheet.dart';

/// Phase 3 · Screen 4 — Saved Addresses (11.png, top row, panel 4).
/// Shares the address book with Cart, Checkout and exchange pickup; the
/// selected (default) address is used by future checkout sessions.
class SavedAddressesScreen extends StatelessWidget {
  const SavedAddressesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutProvider>();
    final addresses = checkout.addresses;
    final defaultId = checkout.defaultAddress?.id;

    return NexstyloPageScaffold(
      header: HeaderIcons.bag,
      tab: NavTab.profile,
      children: [
        const ScreenHeading(title: 'My Addresses'),
        const SizedBox(height: 6),
        for (var i = 0; i < addresses.length; i++) ...[
          SavedAddressTile(
            address: addresses[i],
            selected: addresses[i].id == defaultId,
            onSelect: () => _makeDefault(context, addresses[i]),
            onEdit: () => _edit(context, addresses[i]),
            onDelete: () => _delete(context, addresses[i]),
          ),
          if (i != addresses.length - 1)
            const Divider(height: 1, color: AppColors.border),
        ],
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => _add(context),
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text('Add New Address'),
        ),
        const SizedBox(height: 16),
        const InformationBanner(
          icon: Icons.info_outline_rounded,
          tone: BannerTone.blue,
          emphasizeTitle: false,
          title:
              'Your addresses are saved on this device and used only for '
              'order deliveries in this demo. Use fictional details.',
        ),
      ],
    );
  }

  void _snack(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _makeDefault(BuildContext context, Address a) {
    final checkout = context.read<CheckoutProvider>();
    if (checkout.defaultAddress?.id == a.id) return;
    checkout.setDefaultAddress(a.id);
    _snack(context, '${a.type} is now your default delivery address');
  }

  Future<void> _add(BuildContext context) async {
    final created = await showAddressFormSheet(context, select: false);
    if (created == null || !context.mounted) return;
    final checkout = context.read<CheckoutProvider>();
    // In remote mode the sheet has already saved it on the server.
    if (!checkout.remote) checkout.addAddress(created, select: false);
    _snack(context, 'Address added');
  }

  Future<void> _edit(BuildContext context, Address a) async {
    final updated = await showAddressFormSheet(context, initial: a);
    if (updated == null || !context.mounted) return;
    final checkout = context.read<CheckoutProvider>();
    if (!checkout.remote) checkout.updateAddress(updated);
    _snack(context, 'Address updated');
  }

  Future<void> _delete(BuildContext context, Address a) async {
    final checkout = context.read<CheckoutProvider>();
    if (!checkout.canDeleteAddresses) {
      _snack(context, 'Saved addresses can be edited but not deleted');
      return;
    }
    if (checkout.addresses.length <= 1) {
      _snack(context, 'Keep at least one address for deliveries');
      return;
    }
    final ok = await AppDialogs.confirm(
      context,
      title: 'Delete address?',
      message:
          'Remove the ${a.type} address? Orders already placed keep their '
          'own delivery address.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    checkout.deleteAddress(a.id);
    _snack(context, 'Address deleted');
  }
}
