import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../models/coupon_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/coupon_provider.dart';
import '../../widgets/account/coupon_card.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/count_chip_row.dart';
import '../../widgets/common/demo_note.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';

/// Phase 3 · Screen 5 — My Coupons (11.png, top row, panel 5). Applying a
/// coupon uses the shared cart and pricing rules; a coupon is only marked
/// used after a successful (simulated) order.
class MyCouponsScreen extends StatelessWidget {
  const MyCouponsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final coupons = context.watch<CouponProvider>();
    final applied = context.select<CartProvider, String?>(
      (c) => c.appliedCoupon?.code,
    );
    final visible = coupons.visible;
    final allAvailable = coupons.coupons
        .where((c) => coupons.stateOf(c) == CouponState.available)
        .toList();

    return NexstyloPageScaffold(
      header: HeaderIcons.bag,
      tab: NavTab.profile,
      body: ListView(
        padding: const EdgeInsets.only(top: 14, bottom: 24),
        children: [
          CountChipRow<CouponFilter>(
            chips: [
              for (final f in CouponFilter.values)
                CountChip(f, f.label, coupons.countFor(f)),
            ],
            selected: coupons.filter,
            onSelected: coupons.setFilter,
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                if (visible.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Text(
                      'No coupons here yet.',
                      style: TextStyle(color: AppColors.secondaryText),
                    ),
                  ),
                for (final c in visible)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: CouponCard(
                      coupon: c,
                      state: coupons.stateOf(c),
                      accentIndex: allAvailable.indexOf(c).clamp(0, 99),
                      usedOn: coupons.usedOn(c.code),
                      applied: applied == c.code,
                      onApply: () => _apply(context, c),
                    ),
                  ),
                const SizedBox(height: 4),
                const DemoNote(
                  'Demo coupons. One coupon per order; single-use coupons are '
                  'marked used after a successful simulated order.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _apply(BuildContext context, Coupon coupon) async {
    final cart = context.read<CartProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    void snack(String text, {SnackBarAction? action}) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));

    if (cart.isEmpty) {
      snack(
        'Add items to your bag to use ${coupon.code}',
        action: SnackBarAction(
          label: 'SHOP',
          textColor: AppColors.white,
          onPressed: () => nav.popUntil(
            (r) => r.settings.name == AppRoutes.shop || r.isFirst,
          ),
        ),
      );
      return;
    }
    final current = cart.appliedCoupon;
    if (current != null && current.code != coupon.code) {
      final replace = await AppDialogs.confirm(
        context,
        title: 'Replace coupon?',
        message:
            '${current.code} is applied to your bag. Only one coupon can be '
            'used per order. Replace it with ${coupon.code}?',
        confirmLabel: 'Replace',
      );
      if (!replace) return;
    }
    // If the new coupon is rejected the previous one stays applied.
    final result = await cart.applyCouponAsync(coupon.code);
    snack(
      result.message,
      action: result.success
          ? SnackBarAction(
              label: 'VIEW BAG',
              textColor: AppColors.white,
              onPressed: () => nav.pushNamed(AppRoutes.cart),
            )
          : null,
    );
  }
}
