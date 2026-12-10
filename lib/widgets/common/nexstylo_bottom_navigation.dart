import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_nav.dart';
import '../../core/routes/app_routes.dart';
import 'app_dialogs.dart';

/// Destinations of the account / orders bottom navigation.
enum NavTab { home, categories, wishlist, orders, profile }

/// A single bottom-navigation destination.
class BottomNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const BottomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });
}

/// Reusable bottom navigation bar driving both the Shop and Orders layouts
/// from one shared architecture.
class NexstyloBottomNavigation extends StatelessWidget {
  final List<BottomNavItem> items;

  const NexstyloBottomNavigation({super.key, required this.items});

  /// Shop reference layout: Home · Shop · Search · Wishlist · Account.
  factory NexstyloBottomNavigation.shop(BuildContext context) {
    return NexstyloBottomNavigation(
      items: [
        BottomNavItem(
          icon: Icons.home_outlined,
          activeIcon: Icons.home_rounded,
          label: 'Home',
          onTap: () => AppDialogs.comingSoon(context, feature: 'Home'),
        ),
        BottomNavItem(
          icon: Icons.grid_view_rounded,
          activeIcon: Icons.grid_view_rounded,
          label: 'Shop',
          selected: true,
          onTap: () {},
        ),
        BottomNavItem(
          icon: Icons.search_rounded,
          activeIcon: Icons.search_rounded,
          label: 'Search',
          onTap: () => AppNav.openTab(context, AppRoutes.search),
        ),
        BottomNavItem(
          icon: Icons.favorite_border_rounded,
          activeIcon: Icons.favorite_rounded,
          label: 'Wishlist',
          onTap: () => AppNav.openTab(context, AppRoutes.wishlist),
        ),
        BottomNavItem(
          icon: Icons.person_outline_rounded,
          activeIcon: Icons.person_rounded,
          label: 'Account',
          // My Account (Profile) links to My Orders and the other sections.
          onTap: () => AppNav.openTab(context, AppRoutes.profile),
        ),
      ],
    );
  }

  /// Orders reference layout: Home · Categories · Wishlist · Orders · Profile.
  factory NexstyloBottomNavigation.orders(
    BuildContext context, {
    bool ordersSelected = true,
    VoidCallback? onOrders,
  }) => NexstyloBottomNavigation.tabs(
    context,
    current: ordersSelected ? NavTab.orders : null,
    onOrders: onOrders,
  );

  /// Home · Categories · Wishlist · Orders · Profile with [current] active.
  /// Tapping the active tab does nothing; other tabs return to that screen if
  /// it is already open, else open it.
  factory NexstyloBottomNavigation.tabs(
    BuildContext context, {
    NavTab? current,
    VoidCallback? onOrders,
  }) {
    void go(NavTab tab, String route) {
      if (tab == current) return;
      AppNav.openTab(context, route);
    }

    return NexstyloBottomNavigation(
      items: [
        BottomNavItem(
          icon: Icons.home_outlined,
          activeIcon: Icons.home_rounded,
          label: 'Home',
          onTap: () => AppNav.home(context),
        ),
        BottomNavItem(
          icon: Icons.grid_view_outlined,
          activeIcon: Icons.grid_view_rounded,
          label: 'Categories',
          // Search hosts Shop by Category.
          onTap: () => AppNav.openTab(context, AppRoutes.search),
        ),
        BottomNavItem(
          icon: Icons.favorite_border_rounded,
          activeIcon: Icons.favorite_rounded,
          label: 'Wishlist',
          selected: current == NavTab.wishlist,
          onTap: () => go(NavTab.wishlist, AppRoutes.wishlist),
        ),
        BottomNavItem(
          icon: Icons.receipt_long_outlined,
          activeIcon: Icons.receipt_long_rounded,
          label: 'Orders',
          selected: current == NavTab.orders,
          onTap: () {
            if (onOrders != null) {
              onOrders();
            } else {
              go(NavTab.orders, AppRoutes.orders);
            }
          },
        ),
        BottomNavItem(
          icon: Icons.person_outline_rounded,
          activeIcon: Icons.person_rounded,
          label: 'Profile',
          selected: current == NavTab.profile,
          onTap: () => go(NavTab.profile, AppRoutes.profile),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(children: items.map((item) => _buildItem(item)).toList()),
        ),
      ),
    );
  }

  Widget _buildItem(BottomNavItem item) {
    final color = item.selected
        ? AppColors.primaryText
        : AppColors.secondaryText;
    return Expanded(
      child: GestureDetector(
        onTap: item.onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              item.selected ? item.activeIcon : item.icon,
              size: 24,
              color: color,
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: TextStyle(
                fontSize: 11,
                fontWeight: item.selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            // Small red active indicator.
            Container(
              height: 2.5,
              width: 18,
              decoration: BoxDecoration(
                color: item.selected
                    ? AppColors.discountRed
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
