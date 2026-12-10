import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/routes/app_nav.dart';
import '../../core/routes/app_routes.dart';
import '../../core/routes/order_navigation.dart';
import '../../data/mock_products.dart';
import '../../models/notification_model.dart';
import '../../providers/exchange_return_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/product_provider.dart';

/// Where each notification leads. Opening always marks it read.
class NotificationNavigation {
  NotificationNavigation._();

  static void open(BuildContext context, AppNotification n) {
    context.read<NotificationProvider>().markRead(n.id);
    switch (n.kind) {
      case NotificationKind.outForDelivery:
        if (n.orderId != null) {
          return OrderNavigation.trackOrder(context, n.orderId!);
        }
      case NotificationKind.delivered:
        if (n.orderId != null) {
          return OrderNavigation.orderDetails(context, n.orderId!);
        }
      case NotificationKind.exchangeCompleted:
      case NotificationKind.refundProcessed:
        final r = context.read<ExchangeReturnProvider>().byId(
          n.requestId ?? '',
        );
        if (r != null) return OrderNavigation.openRequest(context, r);
      case NotificationKind.priceDrop:
      case NotificationKind.backInStock:
        final p = productById(n.productId ?? '');
        if (p != null) {
          Navigator.pushNamed(context, AppRoutes.productDetails, arguments: p);
          return;
        }
      default:
        break;
    }
    Navigator.pushNamed(
      context,
      AppRoutes.notificationDetails,
      arguments: n.id,
    );
  }

  /// Opens the Shop filtered to [category] (and optionally discounted items).
  static void shopCollection(
    BuildContext context, {
    String category = 'All',
    bool discountedOnly = false,
  }) {
    final products = context.read<ProductProvider>()
      ..clearSearch()
      ..clearFilters();
    if (discountedOnly) products.applyFilters(onlyDiscounted: true);
    products.setCategory(category);
    AppNav.home(context);
  }
}
