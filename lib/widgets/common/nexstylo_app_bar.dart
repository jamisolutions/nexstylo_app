import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import '../../providers/cart_provider.dart';
import '../../providers/notification_provider.dart';
import 'app_dialogs.dart';

/// The NEXSTYLO brand wordmark (logo + tagline).
class NexstyloWordmark extends StatelessWidget {
  final bool showTagline;
  final double size;
  const NexstyloWordmark({super.key, this.showTagline = true, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'NEXSTYLO',
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
            color: AppColors.primaryText,
            height: 1,
          ),
        ),
        if (showTagline) ...[
          const SizedBox(height: 2),
          Text(
            'FASHION FOR EVERY YOU',
            style: TextStyle(
              fontSize: size * 0.34,
              fontWeight: FontWeight.w500,
              letterSpacing: 1.6,
              color: AppColors.secondaryText,
              height: 1,
            ),
          ),
        ],
      ],
    );
  }
}

/// A reusable, configurable top bar. Elements are toggled per screen.
class NexstyloAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool showBack;
  final bool centerLogo;
  final bool showTagline;
  final bool showSearch;
  final bool showWishlist;
  final bool showBag;
  final bool showNotification;
  final bool showSecureCheckout;
  final bool showNeedHelp;
  final bool showSupport;
  final bool showSettings;

  /// Kept for compatibility; the bell badge now shows the live unread count.
  final int notificationCount;
  final VoidCallback? onSearch;
  final VoidCallback? onWishlist;
  final VoidCallback? onNotification;
  final VoidCallback? onNeedHelp;
  final VoidCallback? onSupport;
  final VoidCallback? onSettings;

  /// Overrides the back action (defaults to `Navigator.maybePop`).
  final VoidCallback? onBack;

  const NexstyloAppBar({
    super.key,
    this.showBack = false,
    this.centerLogo = false,
    this.showTagline = true,
    this.showSearch = false,
    this.showWishlist = false,
    this.showBag = false,
    this.showNotification = false,
    this.showSecureCheckout = false,
    this.showNeedHelp = false,
    this.showSupport = false,
    this.showSettings = false,
    this.notificationCount = 0,
    this.onSearch,
    this.onWishlist,
    this.onNotification,
    this.onNeedHelp,
    this.onSupport,
    this.onSettings,
    this.onBack,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final actions = <Widget>[];

    if (showSupport) {
      actions.add(
        _iconAction(
          Icons.headset_mic_outlined,
          onSupport ?? () => AppDialogs.support(context),
        ),
      );
    }
    if (showSearch) {
      actions.add(_iconAction(Icons.search_rounded, onSearch));
    }
    if (showNotification) {
      actions.add(
        Consumer<NotificationProvider>(
          builder: (context, n, _) => _badgeIcon(
            Icons.notifications_none_rounded,
            n.unreadCount,
            onNotification ??
                () => Navigator.pushNamed(context, AppRoutes.notifications),
          ),
        ),
      );
    }
    if (showWishlist) {
      actions.add(_iconAction(Icons.favorite_border_rounded, onWishlist));
    }
    if (showBag) {
      actions.add(
        Consumer<CartProvider>(
          builder: (context, cart, _) => _badgeIcon(
            Icons.shopping_bag_outlined,
            cart.itemCount,
            () => Navigator.pushNamed(context, AppRoutes.cart),
          ),
        ),
      );
    }
    if (showSettings) {
      actions.add(_iconAction(Icons.settings_outlined, onSettings));
    }
    if (showSecureCheckout) {
      actions.add(_secureIndicator());
    }
    if (showNeedHelp) {
      actions.add(_needHelp());
    }

    return SafeArea(
      bottom: false,
      child: Container(
        height: preferredSize.height,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
        decoration: const BoxDecoration(
          color: AppColors.background,
          border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: Row(
          children: [
            if (showBack)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: onBack ?? () => Navigator.maybePop(context),
                  behavior: HitTestBehavior.opaque,
                  child: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                ),
              ),
            if (centerLogo) const Spacer(),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: NexstyloWordmark(showTagline: showTagline),
              ),
            ),
            const Spacer(),
            ...actions,
          ],
        ),
      ),
    );
  }

  Widget _iconAction(IconData icon, VoidCallback? onTap) {
    return Padding(
      padding: const EdgeInsets.only(left: 14),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Icon(icon, size: 24, color: AppColors.primaryText),
      ),
    );
  }

  Widget _badgeIcon(IconData icon, int count, VoidCallback? onTap) {
    return Padding(
      padding: const EdgeInsets.only(left: 14),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(icon, size: 24, color: AppColors.primaryText),
            if (count > 0)
              Positioned(
                right: -6,
                top: -6,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.discountRed,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      height: 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _secureIndicator() {
    return Row(
      children: const [
        Icon(
          Icons.lock_outline_rounded,
          size: 18,
          color: AppColors.primaryText,
        ),
        SizedBox(width: 6),
        Text(
          'Secure Checkout',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  Widget _needHelp() {
    return GestureDetector(
      onTap: onNeedHelp,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: const [
          Icon(Icons.headset_mic_outlined, size: 20),
          SizedBox(width: 6),
          Text(
            'Need Help?',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
