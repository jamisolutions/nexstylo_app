import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/mock_coupons.dart';
import '../../models/checkout_model.dart';
import '../../models/combo_models.dart';
import '../../providers/cart_provider.dart';
import '../../providers/combo_provider.dart';
import '../../providers/checkout_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../widgets/cart/cart_item_card.dart';
import '../../widgets/cart/coupon_input.dart';
import '../../widgets/cart/price_details_card.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/empty_state_widget.dart';
import '../../widgets/common/information_banner.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/product_image.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/product/product_card.dart';

/// Screen 3 — Shopping Cart (reference 4.png).
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final combos = Provider.of<ComboProvider?>(context);
    final empty = cart.isEmpty && (combos?.cart.isEmpty ?? true);
    final breakdown = _withCombos(cart.breakdown, combos);

    return Scaffold(
      appBar: const NexstyloAppBar(
        showBack: true,
        showWishlist: true,
        showBag: true,
      ),
      bottomNavigationBar: empty
          ? null
          : _CheckoutBar(
              breakdown: breakdown,
              blocked: combos?.cartHasProblem ?? false,
            ),
      body: SafeArea(
        top: false,
        child: empty
            ? EmptyStateWidget(
                icon: Icons.shopping_bag_outlined,
                title: 'Your cart is empty',
                message:
                    'Looks like you haven\'t added anything yet. Start exploring '
                    'our latest collection.',
                actionLabel: 'Continue Shopping',
                onAction: () => Navigator.popUntil(
                  context,
                  ModalRoute.withName(AppRoutes.shop),
                ),
              )
            : _CartBody(cart: cart),
      ),
    );
  }
}

class _CartBody extends StatelessWidget {
  final CartProvider cart;
  const _CartBody({required this.cart});

  @override
  Widget build(BuildContext context) {
    final combos = Provider.of<ComboProvider?>(context);
    final breakdown = _withCombos(cart.breakdown, combos);
    final recs = context.read<ProductProvider>().recommendations(limit: 6);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        12,
        AppSizes.screenPadding,
        24,
      ),
      children: [
        // Header row
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            GestureDetector(
              onLongPress: cart.loadTestFixture, // demo/test fixture
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'My Cart',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '(${cart.itemCount} Items)',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => _confirmClear(context),
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: const [
                  Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.primaryText,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Clear Cart',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        // Delivery is free with no fee on the real backend, so the demo
        // "add ₹X for free delivery" banner is demo-only.
        if (!cart.remote) _DeliveryBanner(breakdown: breakdown),
        const SizedBox(height: 16),
        // Items
        ...cart.items.map(
          (item) => Column(
            children: [
              CartItemCard(
                item: item,
                onIncrement: () => cart.increment(item.lineId),
                onDecrement: () => cart.decrement(item.lineId),
                onDelete: () => cart.remove(item.lineId),
              ),
              const Divider(height: 28),
            ],
          ),
        ),
        if (combos != null)
          for (final line in combos.cart) ...[
            _ComboLine(line: line, provider: combos),
            const Divider(height: 28),
          ],
        InformationBanner(
          icon: Icons.favorite_border_rounded,
          tone: BannerTone.pink,
          title: 'Save for later',
          subtitle: 'Move items to wishlist',
          trailing: const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.secondaryText,
          ),
          onTap: () => _saveForLater(context),
        ),
        const SizedBox(height: 22),
        // Recommendations (horizontal)
        SectionHeader(
          title: 'You May Also Like',
          actionLabel: 'See all',
          onAction: () {},
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 300,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: recs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (_, i) => ProductCard(product: recs[i], width: 160),
          ),
        ),
        const SizedBox(height: 24),
        // Coupon
        Row(
          children: const [
            Icon(Icons.local_offer_outlined, size: 20),
            SizedBox(width: 8),
            Text(
              'Apply Coupon / Promo Code',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 12),
        CouponInput(
          appliedCoupon: cart.appliedCoupon,
          couponDiscountP: breakdown.couponDiscountP,
          onApply: cart.applyCouponAsync,
          onRemove: cart.removeCoupon,
        ),
        const SizedBox(height: 22),
        // The backend has no list of customer coupons, so the demo offers
        // list is only shown in demo mode.
        if (!cart.remote)
          _AvailableOffers(
            onApply: (code) {
              final res = cart.applyCoupon(code);
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(res.message)));
            },
          ),
        const SizedBox(height: 10),
        const Divider(height: 28),
        PriceDetailsCard(
          price: breakdown,
          couponCode: cart.appliedCoupon?.code,
        ),
        const SizedBox(height: 22),
        const Divider(height: 1),
        const SizedBox(height: 16),
        const _DeliverToSection(),
        const SizedBox(height: 16),
        const Divider(height: 1),
        const SizedBox(height: 16),
        const _CheckoutReassurance(),
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await AppDialogs.confirm(
      context,
      title: 'Clear Cart?',
      message: 'This will remove all items from your cart.',
      confirmLabel: 'Clear',
      destructive: true,
    );
    if (ok) cart.clear();
  }

  void _saveForLater(BuildContext context) {
    final wishlist = context.read<WishlistProvider>();
    for (final item in cart.items) {
      wishlist.add(item.product.id);
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Items saved to wishlist')));
  }
}

class _DeliveryBanner extends StatelessWidget {
  final PriceBreakdown breakdown;
  const _DeliveryBanner({required this.breakdown});

  @override
  Widget build(BuildContext context) {
    final free = breakdown.freeShipping;
    final toFree = PricingService.freeDeliveryThresholdP - breakdown.subtotalP;
    final toOffer = PricingService.amountToNextOfferP(breakdown.subtotalP);

    final title = free
        ? 'Yay! You get FREE delivery on this order'
        : 'Add ${CurrencyFormatter.fromPaise(toFree)} more to get FREE delivery';
    final subtitle = free && toOffer > 0
        ? 'Add ${CurrencyFormatter.fromPaise(toOffer)} more to get an extra 5% off'
        : (free ? 'Enjoy free shipping on your order' : null);

    return InformationBanner(
      icon: Icons.check_circle_rounded,
      title: title,
      subtitle: subtitle,
    );
  }
}

class _AvailableOffers extends StatelessWidget {
  final ValueChanged<String> onApply;
  const _AvailableOffers({required this.onApply});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: AppColors.discountRed,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.percent_rounded,
                size: 14,
                color: AppColors.white,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Available Offers',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => Navigator.pushNamed(context, AppRoutes.myCoupons),
              child: Row(
                children: const [
                  Text(
                    'See all',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...kMockCoupons.map(
          (c) => InkWell(
            onTap: () => onApply(c.code),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.favorite_border_rounded,
                    size: 18,
                    color: AppColors.secondaryText,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          c.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.secondaryText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeliverToSection extends StatelessWidget {
  const _DeliverToSection();

  @override
  Widget build(BuildContext context) {
    final address = context.watch<CheckoutProvider>().selectedAddress;
    if (address == null) return const SizedBox.shrink();
    final window = DateFormatter.estimate();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.location_on_outlined, size: 20),
            const SizedBox(width: 8),
            const Text(
              'Deliver to',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () =>
                  Navigator.pushNamed(context, AppRoutes.savedAddresses),
              child: Row(
                children: const [
                  Icon(Icons.edit_outlined, size: 15),
                  SizedBox(width: 4),
                  Text(
                    'Edit',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${address.type}  ·  ${address.name}',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        Text(
          address.singleLine,
          style: const TextStyle(
            fontSize: 13,
            height: 1.4,
            color: AppColors.secondaryText,
          ),
        ),
        const SizedBox(height: 12),
        InformationBanner(
          icon: Icons.local_shipping_outlined,
          title: 'Estimated Delivery',
          subtitle: window.range,
          trailing: const Text(
            'Free Delivery',
            style: TextStyle(
              color: AppColors.successGreen,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _CheckoutReassurance extends StatelessWidget {
  const _CheckoutReassurance();

  static const _items = [
    [Icons.autorenew_rounded, 'Easy\nReturns'],
    [Icons.payments_outlined, 'Cash on\nDelivery'],
    [Icons.verified_user_outlined, 'Genuine\nProducts'],
    [Icons.headset_mic_outlined, '24/7\nSupport'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Icon(Icons.verified_user_rounded, size: 22),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '100% Secure Checkout',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'Your information is safe with us',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: _items.map((it) {
            return Expanded(
              child: Column(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: AppColors.lightGrey,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      it[0] as IconData,
                      size: 20,
                      color: AppColors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    it[1] as String,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        const Text(
          'Demo business labels for this prototype.',
          style: TextStyle(fontSize: 11, color: AppColors.secondaryText),
        ),
      ],
    );
  }
}

PriceBreakdown _withCombos(PriceBreakdown b, ComboProvider? combos) =>
    combos == null
    ? b
    : b.withCombos(
        priceP: combos.cartTotalP,
        listP: combos.cartListTotalP,
        units: combos.cartCount,
      );

class _ComboLine extends StatelessWidget {
  final CartCombo line;
  final ComboProvider provider;
  const _ComboLine({required this.line, required this.provider});

  @override
  Widget build(BuildContext context) {
    final c = line.combo;
    void say(String? error) {
      if (error == null) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 72,
                height: 90,
                child: ProductImage(assetPath: c.image),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Combo · ${line.picks.map((p) => p.size).join(', ')}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        CurrencyFormatter.fromPaise(line.linePriceP),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        CurrencyFormatter.fromPaise(line.lineListP),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.secondaryText,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async => say(await provider.remove(line)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.remove_circle_outline_rounded),
              onPressed: () async =>
                  say(await provider.setQuantity(line, line.quantity - 1)),
            ),
            Text('${line.quantity}'),
            IconButton(
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: () async =>
                  say(await provider.setQuantity(line, line.quantity + 1)),
            ),
          ],
        ),
        if (line.problem != null)
          Text(
            line.problem!,
            style: const TextStyle(
              color: AppColors.discountRed,
              fontSize: 12.5,
            ),
          ),
      ],
    );
  }
}

class _CheckoutBar extends StatelessWidget {
  final PriceBreakdown breakdown;
  final bool blocked;
  const _CheckoutBar({required this.breakdown, this.blocked = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.screenPadding,
            12,
            AppSizes.screenPadding,
            12,
          ),
          child: ElevatedButton(
            onPressed: blocked
                ? null
                : () {
                    final cart = context.read<CartProvider>();
                    context.read<CheckoutProvider>().startFromCart(
                      cart,
                      combos: Provider.of<ComboProvider?>(
                        context,
                        listen: false,
                      ),
                    );
                    Navigator.pushNamed(context, AppRoutes.checkoutAddress);
                  },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Proceed to Checkout  ·  '
                  '${CurrencyFormatter.fromPaise(breakdown.totalPayableP)}',
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
