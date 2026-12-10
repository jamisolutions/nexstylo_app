import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/validators.dart';
import '../../models/product_model.dart';
import '../../providers/checkout_provider.dart';
import '../../core/network/api_exception.dart';
import '../../services/delivery_api.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/nexstylo_app_bar.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/product/product_summary_card.dart';

@immutable
class DeliveryArgs {
  final Product product;
  final String? color;
  final String? size;

  /// Prefilled and checked on open when provided.
  final String? pincode;

  const DeliveryArgs({
    required this.product,
    this.color,
    this.size,
    this.pincode,
  });
}

/// Screen 22 — Delivery Availability (reference 22.png). Serviceability and
/// the estimated delivery date come from the backend (`POST check-pincode`,
/// backed by the Delhivery courier API).
class DeliveryAvailabilityScreen extends StatefulWidget {
  final DeliveryArgs args;

  const DeliveryAvailabilityScreen({super.key, required this.args});

  @override
  State<DeliveryAvailabilityScreen> createState() =>
      _DeliveryAvailabilityScreenState();
}

class _DeliveryAvailabilityScreenState
    extends State<DeliveryAvailabilityScreen> {
  final _pin = TextEditingController();
  final _focus = FocusNode();
  String? _error;
  DeliveryEstimate? _info;
  bool _loading = false;
  bool _expanded = false;
  int _requestId = 0;

  Product get product => widget.args.product;

  @override
  void initState() {
    super.initState();
    // Prefill: explicit pincode, else the saved delivery address.
    final checkout = Provider.of<CheckoutProvider?>(context, listen: false);
    final initial =
        widget.args.pincode ?? checkout?.selectedAddress?.pincode ?? '';
    _pin.text = initial;
    _pin.addListener(() => setState(() {}));
    if (Validators.isPincode(initial)) _check();
  }

  @override
  void dispose() {
    _pin.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final pin = _pin.text.trim();
    _focus.unfocus();
    if (!Validators.isPincode(pin)) {
      setState(() {
        _info = null;
        _expanded = false;
        _error = pin.isEmpty
            ? 'Enter your 6-digit pincode'
            : 'Enter a valid 6-digit Indian pincode';
      });
      return;
    }
    final id = ++_requestId;
    setState(() {
      _info = null;
      _error = null;
      _expanded = false;
      _loading = true;
    });
    try {
      final info = await DeliveryApi.check(pin);
      if (!mounted || id != _requestId) return;
      setState(() {
        _info = info;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _change() {
    _requestId++;
    setState(() {
      _info = null;
      _loading = false;
      _error = null;
      _pin.clear();
    });
    _focus.requestFocus();
  }

  String _short(DateTime d) => DateFormatter.shortDate(d);

  @override
  Widget build(BuildContext context) {
    final info = _info;
    return Scaffold(
      appBar: NexstyloAppBar(
        showBack: true,
        showSearch: true,
        showBag: true,
        onSearch: () => Navigator.pushNamed(context, AppRoutes.search),
      ),
      bottomNavigationBar: NexstyloBottomNavigation.tabs(context),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(
          AppSizes.screenPadding,
          18,
          AppSizes.screenPadding,
          24,
        ),
        children: [
          const Text(
            'Delivery Availability',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Check delivery options, estimated delivery date and charges for '
            'your location.',
            style: TextStyle(fontSize: 14.5, color: AppColors.secondaryText),
          ),
          const SizedBox(height: 16),
          ProductSummaryCard(
            product: product,
            color: widget.args.color,
            size: widget.args.size,
          ),
          const SizedBox(height: 20),
          const Text(
            'Enter Pincode',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _pin,
                  focusNode: _focus,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  onSubmitted: (_) => _check(),
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    hintText: '6-digit pincode',
                    errorText: _error,
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    suffixIcon: _pin.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear pincode',
                            onPressed: _change,
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 50,
                width: 108,
                child: ElevatedButton(
                  onPressed: _check,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                  ),
                  child: const Text('Check'),
                ),
              ),
            ],
          ),
          if (info != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: AppColors.secondaryText,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    info.place.isEmpty ? info.pincode : info.place,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ),
                InkWell(
                  onTap: _change,
                  child: const Text(
                    'Change',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _StatusBanner(available: info.serviceable),
          ],
          if (_loading) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
          ] else if (info == null) ...[
            const SizedBox(height: 14),
            const Text(
              'Enter your pincode and tap Check to see delivery options.',
              style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
            ),
          ],
          if (info != null && info.serviceable) ...[
            const SizedBox(height: 12),
            _standardCard(info),
            const SizedBox(height: 12),
            _journey(info),
          ],
          const SizedBox(height: 16),
          _infoCards(),
        ],
      ),
    );
  }

  Widget _standardCard(DeliveryEstimate info) {
    final eta = info.expectedDelivery;
    final days = info.tatDays;
    return _OptionCard(
      icon: Icons.calendar_month_outlined,
      caption: 'Estimated Delivery',
      title: eta == null ? 'Date not available' : DateFormatter.dayMon(eta),
      subtitle: days == null
          ? 'Standard Delivery'
          : 'Standard Delivery ($days day${days == 1 ? '' : 's'})',
      selected: true,
      expanded: _expanded,
      onTap: () => setState(() => _expanded = !_expanded),
      details: [
        if (info.pickupDate != null)
          'Handed to the courier on ${DateFormatter.dayMon(info.pickupDate!)}.',
        'Estimate provided by our courier partner for your pincode.',
      ],
    );
  }

  Widget _journey(DeliveryEstimate info) {
    final eta = info.expectedDelivery;
    final pickup = info.pickupDate;
    final steps = [
      (Icons.shopping_bag_outlined, 'Order Placed', 'Today'),
      (
        Icons.local_shipping_outlined,
        'Shipped',
        pickup == null ? '—' : _short(pickup),
      ),
      (
        Icons.home_outlined,
        'Delivered',
        eta == null ? '—' : 'By ${_short(eta)}',
      ),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Journey',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < steps.length; i++)
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: i == 0 ? const SizedBox() : const _Dashes(),
                          ),
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: i == 0
                                  ? AppColors.primaryBlack
                                  : AppColors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Icon(
                              steps[i].$1,
                              size: 19,
                              color: i == 0
                                  ? AppColors.white
                                  : AppColors.secondaryText,
                            ),
                          ),
                          Expanded(
                            child: i == steps.length - 1
                                ? const SizedBox()
                                : const _Dashes(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        steps[i].$2,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: i == 0
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: i == 0
                              ? AppColors.primaryText
                              : AppColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        steps[i].$3,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoCards() {
    final cards = [
      (
        Icons.local_shipping_outlined,
        'Reliable Delivery',
        'Safe & Secure',
        () => AppDialogs.info(
          context,
          title: 'Reliable Delivery',
          body:
              'Orders are packed securely and handed to our courier '
              'partner, with tracking from My Orders.',
        ),
      ),
      (
        Icons.inventory_2_outlined,
        'Easy Returns',
        '7-Day Return',
        () => AppDialogs.info(
          context,
          title: 'Easy Returns',
          body:
              'Return or exchange most items within 7 days of delivery from '
              'My Orders. Items must be unused with tags attached.',
        ),
      ),
      (
        Icons.verified_user_outlined,
        '100% Original',
        'Genuine Products',
        () => AppDialogs.info(
          context,
          title: '100% Original',
          body:
              'Every NEXSTYLO product is sourced directly and quality '
              'checked before dispatch.',
        ),
      ),
      (
        Icons.headset_mic_outlined,
        'Need Help?',
        'Contact Support',
        () => Navigator.pushNamed(context, AppRoutes.contactUs),
      ),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) const VerticalDivider(width: 1),
              Expanded(
                child: InkWell(
                  onTap: cards[i].$4,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      children: [
                        Icon(cards[i].$1, size: 26),
                        const SizedBox(height: 6),
                        Text(
                          cards[i].$2,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          cards[i].$3,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final bool available;
  const _StatusBanner({required this.available});

  @override
  Widget build(BuildContext context) {
    final color = available ? AppColors.successGreen : AppColors.discountRed;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: available ? AppColors.lightGreen : AppColors.lightPink,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              available
                  ? Icons.local_shipping_outlined
                  : Icons.do_not_disturb_alt_rounded,
              size: 36,
              color: color,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    available ? 'Delivery Available' : 'Delivery Not Available',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    available
                        ? 'Yay! We deliver to your location.'
                        : 'Sorry, we don\'t deliver to this pincode yet. '
                              'Try another pincode.',
                    style: TextStyle(fontSize: 13.5, color: color),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final IconData icon;
  final String caption;
  final String title;
  final String subtitle;
  final bool selected;
  final bool expanded;
  final VoidCallback? onTap;
  final List<String> details;

  const _OptionCard({
    required this.icon,
    required this.caption,
    required this.title,
    required this.subtitle,
    this.selected = false,
    this.expanded = false,
    this.onTap,
    this.details = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? AppColors.primaryBlack : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(icon, size: 30, color: AppColors.primaryText),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  caption,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.secondaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                    ),
                  ],
                ),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 200),
                  crossFadeState: expanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(left: 46, top: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final d in details)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Icon(
                                    Icons.check_rounded,
                                    size: 15,
                                    color: AppColors.successGreen,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    d,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dashes extends StatelessWidget {
  const _Dashes();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final n = (box.maxWidth / 6).floor();
        return Row(
          children: [
            for (var i = 0; i < n; i++)
              Container(
                width: 3,
                height: 1.5,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                color: AppColors.border,
              ),
          ],
        );
      },
    );
  }
}
