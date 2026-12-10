import 'package:flutter/material.dart';
import 'app_routes.dart';

/// Shared navigation helpers for tab-like destinations and the auth flow.
class AppNav {
  AppNav._();

  /// Returns to [routeName] if it is already in the stack, else pushes it —
  /// so tapping a tab never piles up duplicate screens.
  static void openTab(BuildContext context, String routeName) {
    final nav = Navigator.of(context);
    var found = false;
    nav.popUntil((route) {
      if (route.settings.name == routeName) found = true;
      return found || route.isFirst;
    });
    if (!found) nav.pushNamed(routeName);
  }

  /// Back to the Shop (the app's launch screen).
  static void home(BuildContext context) {
    final nav = Navigator.of(context);
    var found = false;
    nav.popUntil((route) {
      if (route.settings.name == AppRoutes.shop) found = true;
      return found || route.isFirst;
    });
    if (!found) nav.pushReplacementNamed(AppRoutes.shop);
  }

  /// After a successful sign-in: drop every auth screen and return to the
  /// screen that opened Login, or to the Shop when there is none.
  static void completeSignIn(BuildContext context) {
    final nav = Navigator.of(context);
    var landedOnAuth = false;
    nav.popUntil((route) {
      final isAuth = AppRoutes.authRoutes.contains(route.settings.name);
      if (route.isFirst) {
        landedOnAuth = isAuth;
        return true;
      }
      return !isAuth;
    });
    if (landedOnAuth) nav.pushReplacementNamed(AppRoutes.shop);
  }

  /// Logout: clear the signed-in stack so Back cannot return to it.
  static void toLoginAfterLogout(BuildContext context) {
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);
  }

  /// Leaves the reset flow for Login without keeping reset screens.
  static void backToLogin(BuildContext context) {
    final nav = Navigator.of(context);
    var found = false;
    nav.popUntil((route) {
      if (route.settings.name == AppRoutes.login) found = true;
      return found || route.isFirst;
    });
    if (!found) nav.pushNamed(AppRoutes.login);
  }
}
