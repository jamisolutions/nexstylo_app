import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/validators.dart';
import '../../models/cart_item_model.dart';
import '../../models/product_model.dart';
import '../../providers/cart_provider.dart';
import '../../providers/checkout_provider.dart';
import '../../providers/product_provider.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/information_banner.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/product_image.dart';
import '../../widgets/common/quantity_selector.dart';
import '../../widgets/product/color_selector.dart';
import '../../widgets/product/product_image_gallery.dart';
import '../../widgets/product/size_selector.dart';
import 'delivery_availability_screen.dart';
import 'size_guide_screen.dart';
import 'widgets/product_sections.dart';
import 'widgets/sold_by_row.dart';

/// Screen 2 — Product Details (reference 3.png). Single continuous page.
class ProductDetailsScreen extends StatefulWidget {
  final Product product;
  const ProductDetailsScreen({super.key, required this.product});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  late String _color;
  late String _size;
  int _quantity = 1;
  final TextEditingController _pincode = TextEditingController();
  String? _deliveryMessage;
  bool _deliveryOk = false;

  late Product _product = widget.product;
  List<Product> _colorVariants = const [];
  List<Product> _related = const [];
  bool _loadingDetail = false;

  Product get product => _product;

  @override
  void initState() {
    super.initState();
    _color = product.colors.isNotEmpty ? product.colors.first.name : '';
    _size = _firstAvailableSize();
    _loadDetail();
  }

  /// API products only list a card; sizes, stock, description, reviews and
  /// colour variants come from the detail endpoint.
  Future<void> _loadDetail() async {
    final provider = context.read<ProductProvider>();
    final cached = provider.detailFor(widget.product.id);
    if (cached == null && widget.product.dbId.isNotEmpty) {
      setState(() => _loadingDetail = true);
    }
    final detail = cached ?? await provider.loadDetail(widget.product);
    if (!mounted) return;
    setState(() {
      _loadingDetail = false;
      if (detail == null) return;
      _product = detail.product;
      _colorVariants = detail.colorVariants;
      _related = detail.related;
      _color = product.colors.isNotEmpty ? product.colors.first.name : '';
      _size = _firstAvailableSize();
    });
  }

  @override
  void dispose() {
    _pincode.dispose();
    super.dispose();
  }

  String _firstAvailableSize() {
    for (final s in product.sizes) {
      if (product.isVariantAvailable(_colorOrFirst(), s)) return s;
    }
    return product.sizes.isNotEmpty ? product.sizes.first : '';
  }

  String _colorOrFirst() =>
      product.colors.isNotEmpty ? product.colors.first.name : '';

  Set<String> get _disabledSizes => product.sizes
      .where((s) => !product.isVariantAvailable(_color, s))
      .toSet();

  void _onColorSelected(String color) {
    setState(() {
      _color = color;
      if (!product.isVariantAvailable(_color, _size)) {
        _size = product.sizes.firstWhere(
          (s) => product.isVariantAvailable(_color, s),
          orElse: () => '',
        );
      }
    });
  }

  bool _validateSelection() {
    if (product.sizes.isNotEmpty && _size.isEmpty) {
      _snack('Please select a size');
      return false;
    }
    if (product.sizes.isNotEmpty &&
        !product.isVariantAvailable(_color, _size)) {
      _snack('Selected variant is unavailable');
      return false;
    }
    return true;
  }

  void _snack(String msg, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), action: action));
  }

  Future<void> _addToBag() async {
    if (!_validateSelection()) return;
    final error = await context.read<CartProvider>().addItem(
      product,
      _color,
      _size,
      quantity: _quantity,
    );
    if (!mounted) return;
    if (error != null) {
      _snack(error);
      return;
    }
    _snack(
      'Added to bag',
      action: SnackBarAction(
        label: 'VIEW BAG',
        textColor: AppColors.white,
        onPressed: () => Navigator.pushNamed(context, AppRoutes.cart),
      ),
    );
  }

  void _buyNow() {
    if (!_validateSelection()) return;
    final item = CartItem(
      product: product,
      color: _color,
      size: _size,
      quantity: _quantity,
    );
    context.read<CheckoutProvider>().startBuyNow(item);
    Navigator.pushNamed(context, AppRoutes.checkoutAddress);
  }

  void _checkDelivery() {
    FocusScope.of(context).unfocus();
    final ok = Validators.isPincode(_pincode.text);
    setState(() {
      _deliveryOk = ok;
      _deliveryMessage = ok ? null : 'Enter a valid 6-digit pincode';
    });
    // Full availability, dates and charges live on Delivery Availability.
    if (ok) _openDelivery(_pincode.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final recommendations = _related.isNotEmpty
        ? _related.take(4).toList()
        : context.read<ProductProvider>().recommendations(
            excludeId: product.id,
            limit: 4,
          );

    return Scaffold(
      appBar: const NexstyloAppBar(
        showBack: true,
        showWishlist: true,
        showBag: true,
      ),
      bottomNavigationBar: _BottomBar(onAddToBag: _addToBag, onBuyNow: _buyNow),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            if (_loadingDetail) const LinearProgressIndicator(minHeight: 2),
            Padding(
              padding: const EdgeInsets.all(AppSizes.screenPadding),
              child: ProductImageGallery(product: product),
            ),
            Padding(
              padding: AppSizes.screenH,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    product.subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ratingRow(),
                  const SizedBox(height: 12),
                  _priceBlock(),
                  const SizedBox(height: 20),
                  if (product.colors.isNotEmpty) ...[
                    _colorSection(),
                    const SizedBox(height: 20),
                  ],
                  if (_colorVariants.isNotEmpty) ...[
                    _moreColours(),
                    const SizedBox(height: 20),
                  ],
                  if (product.sizes.isNotEmpty) ...[
                    _sizeSection(),
                    const SizedBox(height: 20),
                  ],
                  _stockRow(),
                  const SizedBox(height: 16),
                  _quantityRow(),
                  const SizedBox(height: 18),
                  _deliveryChecker(),
                  const SizedBox(height: 12),
                  const SoldByRow(),
                  const SizedBox(height: 16),
                  // Demo bank offers only for bundled demo products; real
                  // offers are the backend coupons.
                  if (product.dbId.isNotEmpty && product.offers.isNotEmpty)
                    InformationBanner(
                      icon: Icons.sell_rounded,
                      tone: BannerTone.pink,
                      title: 'Available Offers',
                      subtitle:
                          '${product.offers.length} coupon'
                          '${product.offers.length == 1 ? '' : 's'} '
                          'available — apply at checkout',
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.secondaryText,
                      ),
                      onTap: () => AppDialogs.info(
                        context,
                        title: 'Available Offers',
                        body: [
                          for (final c in product.offers)
                            '• ${c.code}: ${c.title}'
                                '${c.eligibility == null ? '' : ' (${c.eligibility})'}'
                                '${c.maxDiscountP == null ? '' : ', up to ₹${(c.maxDiscountP! / 100).round()}'}',
                        ].join('\n'),
                      ),
                    ),
                  if (product.dbId.isEmpty)
                    InformationBanner(
                      icon: Icons.sell_rounded,
                      tone: BannerTone.pink,
                      title: 'Available Offers',
                      subtitle:
                          'Get up to ${product.discountPercent}% off with '
                          'bank offers',
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.secondaryText,
                      ),
                      onTap: () => AppDialogs.info(
                        context,
                        title: 'Available Offers',
                        body:
                            '• 10% instant discount on NEX Bank Credit Cards.\n'
                            '• No-cost EMI available on orders above ₹3,000.\n'
                            '• Use code NEXNEW for 10% off your first order.\n\n'
                            'These are demo offers for this prototype.',
                      ),
                    ),
                  const SizedBox(height: 20),
                  ProductInfoSections(product: product),
                  const SizedBox(height: 8),
                  const Divider(height: 32),
                  CustomerReviews(product: product),
                  const Divider(height: 32),
                ],
              ),
            ),
            YouMayAlsoLike(products: recommendations),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _ratingRow() {
    return Wrap(
      spacing: 4,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Icon(Icons.star_rounded, size: 18, color: AppColors.ratingYellow),
        Text(
          '${product.rating}',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        Text(
          '(${_reviewLabel(product.reviewCount)} reviews)',
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 13),
        ),
        if (product.monthlyBought > 0) ...[
          const SizedBox(width: 8),
          const Icon(
            Icons.local_fire_department_rounded,
            size: 16,
            color: AppColors.discountRed,
          ),
          Text(
            '${_countLabel(product.monthlyBought)}+ bought this month',
            style: const TextStyle(fontSize: 13),
          ),
        ],
      ],
    );
  }

  Widget _priceBlock() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              CurrencyFormatter.fromPaise(product.priceP),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            if (product.hasDiscount) ...[
              Text(
                CurrencyFormatter.fromPaise(product.mrpP),
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.secondaryText,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.lightPink,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${product.discountPercent}% OFF',
                  style: const TextStyle(
                    color: AppColors.discountRed,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Inclusive of all taxes',
          style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
        ),
      ],
    );
  }

  Widget _colorSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: 'Color: ',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: _color,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () =>
                  AppDialogs.comingSoon(context, feature: 'All colors'),
              child: Row(
                children: [
                  Text(
                    'See all ${product.colors.length}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ColorSelector(
          colors: product.colors,
          selected: _color,
          onSelected: _onColorSelected,
        ),
      ],
    );
  }

  /// Other colourways of this design (separate backend products).
  Widget _moreColours() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'More colours',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 72,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _colorVariants.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final v = _colorVariants[i];
              return GestureDetector(
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.productDetails,
                  arguments: v,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ProductImage(
                    assetPath: v.images.isEmpty ? '' : v.images.first,
                    width: 58,
                    height: 72,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _sizeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(
                    text: 'Size: ',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: _size,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: _showSizeGuide,
              child: Row(
                children: const [
                  Text(
                    'Size Guide',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizeSelector(
          sizes: product.sizes,
          selected: _size,
          disabled: _disabledSizes,
          onSelected: (s) => setState(() => _size = s),
        ),
      ],
    );
  }

  void _showSizeGuide() {
    Navigator.pushNamed(
      context,
      AppRoutes.sizeGuide,
      arguments: SizeGuideArgs.forProduct(product, size: _size),
    );
  }

  void _openDelivery([String? pincode]) {
    Navigator.pushNamed(
      context,
      AppRoutes.deliveryAvailability,
      arguments: DeliveryArgs(
        product: product,
        color: _color,
        size: _size,
        pincode: pincode,
      ),
    );
  }

  Widget _stockRow() {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: const BoxDecoration(
            color: AppColors.successGreen,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'In stock',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: AppColors.successGreen,
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'Usually ships within 24 hours',
          style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText),
        ),
      ],
    );
  }

  Widget _quantityRow() {
    return Row(
      children: [
        const Text(
          'Quantity',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(width: 18),
        QuantitySelector(
          quantity: _quantity,
          onIncrement: () => setState(() => _quantity++),
          onDecrement: () => setState(() => _quantity--),
          max: 10,
        ),
      ],
    );
  }

  Widget _deliveryChecker() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Check delivery date',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
              GestureDetector(
                onTap: _openDelivery,
                child: const Text(
                  'Delivery options',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _pincode,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(
                    hintText: 'Enter pincode',
                    counterText: '',
                  ),
                  onSubmitted: (_) => _checkDelivery(),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _checkDelivery,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(90, 48),
                  ),
                  child: const Text('Check'),
                ),
              ),
            ],
          ),
          if (_deliveryMessage != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  _deliveryOk
                      ? Icons.check_circle_rounded
                      : Icons.error_outline_rounded,
                  size: 16,
                  color: _deliveryOk
                      ? AppColors.successGreen
                      : AppColors.discountRed,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _deliveryMessage!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: _deliveryOk
                          ? AppColors.successGreen
                          : AppColors.discountRed,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _reviewLabel(int n) =>
      n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}K' : '$n';
  static String _countLabel(int n) =>
      n >= 1000 ? '${(n / 1000).round()}K' : '$n';
}

class _BottomBar extends StatelessWidget {
  final VoidCallback onAddToBag;
  final VoidCallback onBuyNow;
  const _BottomBar({required this.onAddToBag, required this.onBuyNow});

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
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onAddToBag,
                  icon: const Icon(Icons.shopping_bag_outlined, size: 20),
                  label: const Text('Add to Bag'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: onBuyNow,
                  child: const Text('Buy Now'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
