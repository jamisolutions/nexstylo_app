import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/routes/app_routes.dart';
import 'nexstylo_app_bar.dart';
import 'nexstylo_bottom_navigation.dart';

/// Header icon combinations used by the order, account and auth screens.
enum HeaderIcons { supportBag, searchBag, searchBellBag, settings, bag }

/// Scaffold for order, tracking, exchange, account and auth screens:
/// NEXSTYLO app bar, scrollable content, optional pinned actions and the
/// bottom navigation with [tab] highlighted (hidden when [showBottomNav] is
/// false, e.g. on authentication screens).
class NexstyloPageScaffold extends StatelessWidget {
  final HeaderIcons header;
  final List<Widget> children;
  final Widget? bottom;
  final ScrollController? controller;

  /// Active bottom-navigation tab (Orders for order / exchange screens);
  /// `null` highlights none.
  final NavTab? tab;
  final bool showBottomNav;

  /// Replaces the default padded ListView of [children].
  final Widget? body;
  final VoidCallback? onSettings;
  final VoidCallback? onBack;

  const NexstyloPageScaffold({
    super.key,
    required this.header,
    this.children = const [],
    this.bottom,
    this.controller,
    this.tab = NavTab.orders,
    this.showBottomNav = true,
    this.body,
    this.onSettings,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final search =
        header == HeaderIcons.searchBag || header == HeaderIcons.searchBellBag;
    return Scaffold(
      appBar: NexstyloAppBar(
        showBack: true,
        onBack: onBack,
        showSupport: header == HeaderIcons.supportBag,
        showSearch: search,
        showNotification: header == HeaderIcons.searchBellBag,
        showSettings: header == HeaderIcons.settings,
        onSettings: onSettings,
        showBag: header != HeaderIcons.settings,
        onSearch: () => Navigator.pushNamed(context, AppRoutes.search),
      ),
      // Pinned actions sit in the bottom bar slot (above the navigation) so
      // floating SnackBars appear above them instead of covering them.
      bottomNavigationBar: (bottom == null && !showBottomNav)
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (bottom != null)
                  Container(
                    color: AppColors.background,
                    padding: EdgeInsets.fromLTRB(
                      AppSizes.screenPadding,
                      8,
                      AppSizes.screenPadding,
                      showBottomNav
                          ? 12
                          : 12 + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: bottom,
                  ),
                if (showBottomNav)
                  NexstyloBottomNavigation.tabs(
                    context,
                    current: tab,
                    onOrders: tab == NavTab.orders
                        ? () => _openOrders(context)
                        : null,
                  ),
              ],
            ),
      body:
          body ??
          ListView(
            controller: controller,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppSizes.screenPadding,
              16,
              AppSizes.screenPadding,
              20,
            ),
            children: children,
          ),
    );
  }

  /// Orders tab: return to My Orders if it is in the stack, else open it.
  static void _openOrders(BuildContext context) {
    final nav = Navigator.of(context);
    var found = false;
    nav.popUntil((route) {
      if (route.settings.name == AppRoutes.orders) found = true;
      return found || route.isFirst;
    });
    if (!found) nav.pushNamed(AppRoutes.orders);
  }
}
