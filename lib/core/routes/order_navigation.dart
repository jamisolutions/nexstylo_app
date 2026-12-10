import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/exchange_return_model.dart';
import '../../models/order_model.dart';
import '../../models/request_status_model.dart';
import '../../providers/exchange_return_provider.dart';
import 'app_routes.dart';

/// Navigation helpers shared by the order and exchange / return screens, so
/// every entry point routes the same way using real order / request ids.
class OrderNavigation {
  OrderNavigation._();

  static void orderDetails(BuildContext context, String orderId) =>
      Navigator.pushNamed(context, AppRoutes.orderDetails, arguments: orderId);

  static void trackOrder(BuildContext context, String orderId) =>
      Navigator.pushNamed(context, AppRoutes.trackOrder, arguments: orderId);

  /// Starts the exchange / return workflow when the order is eligible;
  /// otherwise explains why not.
  static void startExchangeReturn(BuildContext context, Order order) {
    final er = context.read<ExchangeReturnProvider>();
    final eligibility = er.orderEligibility(order);
    if (eligibility != Eligibility.eligible) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(eligibility.message)));
      return;
    }
    er.startDraft(order);
    Navigator.pushNamed(context, AppRoutes.exchangeSelect, arguments: order.id);
  }

  /// Opens the most relevant screen for a request: completion summaries for
  /// finished exchanges / refunds, otherwise the status tracker.
  static void openRequest(BuildContext context, ExchangeReturnRequest r) {
    final route = switch (r.status) {
      RequestStatus.exchangeCompleted => AppRoutes.exchangeCompleted,
      RequestStatus.refunded => AppRoutes.returnRefunded,
      _ => AppRoutes.exchangeStatus,
    };
    Navigator.pushNamed(context, route, arguments: r.id);
  }

  static void continueShopping(BuildContext context) =>
      Navigator.popUntil(context, ModalRoute.withName(AppRoutes.shop));
}
