import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_nav.dart';
import '../../core/routes/app_routes.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/checkout_provider.dart';
import '../../providers/coupon_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/profile_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../widgets/account/account_dialogs.dart';
import '../../widgets/account/profile_widgets.dart';
import '../../widgets/common/app_dialogs.dart';
import '../../widgets/common/nexstylo_bottom_navigation.dart';
import '../../widgets/common/nexstylo_page_scaffold.dart';
import '../../widgets/common/primary_button.dart';

/// Phase 3 · Screen 1 — My Account / Profile (11.png, top row, panel 1).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = context.watch<ProfileProvider>().profile;
    final wallet = context.watch<WalletProvider>();
    final wishlistCount = context.select<WishlistProvider, int>((w) => w.count);
    final addressCount = context.select<CheckoutProvider, int>(
      (c) => c.addresses.length,
    );
    final couponCount = context.select<CouponProvider, int>(
      (c) => c.countFor(CouponFilter.available),
    );
    final unread = context.select<NotificationProvider, int>(
      (n) => n.unreadCount,
    );

    void open(String route) => Navigator.pushNamed(context, route);

    return NexstyloPageScaffold(
      header: HeaderIcons.settings,
      tab: NavTab.profile,
      onSettings: () => AccountDialogs.settings(context),
      children: [
        if (auth.isSignedIn)
          ProfileHeader(
            profile: profile,
            onEdit: () => AccountDialogs.editProfile(context),
          )
        else
          const _GuestHeader(),
        const SizedBox(height: 16),
        MembershipCard(
          tierLabel: wallet.tier.label,
          points: wallet.rewardPoints,
          onTap: () => open(AppRoutes.wallet),
        ),
        const SizedBox(height: 10),
        ProfileMenuTile(
          icon: Icons.receipt_long_outlined,
          title: 'My Orders',
          onTap: () => open(AppRoutes.orders),
        ),
        ProfileMenuTile(
          icon: Icons.sync_alt_rounded,
          title: 'My Exchanges & Returns',
          onTap: () => open(AppRoutes.myExchangesReturns),
        ),
        ProfileMenuTile(
          icon: Icons.favorite_border_rounded,
          title: 'My Wishlist',
          value: '$wishlistCount',
          onTap: () => AppNav.openTab(context, AppRoutes.wishlist),
        ),
        ProfileMenuTile(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Nexstylo Wallet',
          value: CurrencyFormatter.fromPaise(wallet.balanceP),
          onTap: () => open(AppRoutes.wallet),
        ),
        ProfileMenuTile(
          icon: Icons.location_on_outlined,
          title: 'My Addresses',
          value: '$addressCount',
          onTap: () => open(AppRoutes.savedAddresses),
        ),
        ProfileMenuTile(
          icon: Icons.local_offer_outlined,
          title: 'My Coupons',
          value: '$couponCount',
          onTap: () => open(AppRoutes.myCoupons),
        ),
        ProfileMenuTile(
          icon: Icons.notifications_none_rounded,
          title: 'Notifications',
          value: unread > 0 ? '$unread' : null,
          onTap: () => open(AppRoutes.notifications),
        ),
        const Divider(height: 20, color: AppColors.border),
        ProfileMenuTile(
          icon: Icons.help_outline_rounded,
          title: 'Help & Support',
          onTap: () => open(AppRoutes.helpSupport),
        ),
        ProfileMenuTile(
          icon: Icons.call_outlined,
          title: 'Contact Us',
          onTap: () => open(AppRoutes.contactUs),
        ),
        ProfileMenuTile(
          icon: Icons.info_outline_rounded,
          title: 'About Nexstylo',
          onTap: () => AccountDialogs.about(context),
        ),
        ProfileMenuTile(
          icon: Icons.description_outlined,
          title: 'Legal & Policies',
          onTap: () => AccountDialogs.legal(context),
        ),
        ProfileMenuTile(
          icon: Icons.settings_outlined,
          title: 'Settings',
          onTap: () => AccountDialogs.settings(context),
        ),
        const Divider(height: 20, color: AppColors.border),
        if (auth.isSignedIn)
          ProfileMenuTile(
            icon: Icons.logout_rounded,
            title: 'Logout',
            destructive: true,
            onTap: () => _logout(context),
          )
        else
          ProfileMenuTile(
            icon: Icons.login_rounded,
            title: 'Login / Create Account',
            onTap: () => open(AppRoutes.login),
          ),
      ],
    );
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await AppDialogs.confirm(
      context,
      title: 'Logout?',
      message: 'You will be signed out of your account on this device.',
      confirmLabel: 'Logout',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    AppNav.toLoginAfterLogout(context);
  }
}

class _GuestHeader extends StatelessWidget {
  const _GuestHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const ProfileAvatar(profile: null),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome, Guest',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: PrimaryButton(
                  label: 'Sign in',
                  expand: false,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.login),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
