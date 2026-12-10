import 'package:flutter/material.dart';
import '../../data/mock_seller.dart';
import '../../models/order_model.dart';
import '../../models/product_model.dart';
import '../../screens/combos/combo_details_screen.dart';
import '../../screens/combos/combos_screen.dart';
import '../../screens/account/my_coupons_screen.dart';
import '../../screens/account/profile_screen.dart';
import '../../screens/account/saved_addresses_screen.dart';
import '../../screens/account/wallet_screen.dart';
import '../../screens/account/wishlist_screen.dart';
import '../../screens/auth/forgot_password_screen.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/otp_verification_screen.dart';
import '../../screens/auth/password_reset_success_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/auth/reset_password_screen.dart';
import '../../screens/cart/cart_screen.dart';
import '../../screens/category/category_screen.dart';
import '../../screens/checkout/address_screen.dart';
import '../../screens/checkout/payment_screen.dart';
import '../../screens/checkout/review_order_screen.dart';
import '../../screens/exchanges_returns/exchange_completed_screen.dart';
import '../../screens/exchanges_returns/exchange_return_details_screen.dart';
import '../../screens/exchanges_returns/exchange_return_reason_screen.dart';
import '../../screens/exchanges_returns/exchange_return_review_screen.dart';
import '../../screens/exchanges_returns/exchange_return_select_screen.dart';
import '../../screens/exchanges_returns/exchange_return_status_screen.dart';
import '../../screens/exchanges_returns/exchange_return_success_screen.dart';
import '../../screens/exchanges_returns/my_exchanges_returns_screen.dart';
import '../../screens/exchanges_returns/return_refunded_screen.dart';
import '../../screens/notifications/notification_details_screen.dart';
import '../../screens/notifications/notifications_screen.dart';
import '../../screens/orders/cancel_order_screen.dart';
import '../../screens/orders/cancellation_successful_screen.dart';
import '../../screens/orders/my_orders_screen.dart';
import '../../screens/orders/order_cancelled_screen.dart';
import '../../screens/orders/order_details_screen.dart';
import '../../screens/orders/order_success_screen.dart';
import '../../screens/orders/track_order_screen.dart';
import '../../screens/payment/payment_failed_screen.dart';
import '../../screens/product/delivery_availability_screen.dart';
import '../../screens/product/product_details_screen.dart';
import '../../screens/product/product_reviews_screen.dart';
import '../../screens/product/size_guide_screen.dart';
import '../../screens/product/write_review_screen.dart';
import '../../screens/returns/return_request_screen.dart';
import '../../screens/search/search_results_screen.dart';
import '../../screens/search/search_screen.dart';
import '../../screens/seller/seller_details_screen.dart';
import '../../screens/seller/seller_policy_screen.dart';
import '../../screens/shop/shop_screen.dart';
import '../../screens/support/contact_us_screen.dart';
import '../../screens/support/help_support_screen.dart';
import '../../screens/support/support_thread_screen.dart';
import '../../screens/support/support_tickets_screen.dart';
import 'app_routes.dart';

/// Central route generator. Route names are preserved on each [MaterialPageRoute]
/// so `Navigator.popUntil(ModalRoute.withName(...))` works across the flow.
class AppRouter {
  AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    Widget page;
    switch (settings.name) {
      case AppRoutes.shop:
        page = const ShopScreen();
        break;
      case AppRoutes.productDetails:
        page = ProductDetailsScreen(product: settings.arguments as Product);
        break;
      case AppRoutes.cart:
        page = const CartScreen();
        break;
      case AppRoutes.checkoutAddress:
        page = const AddressScreen();
        break;
      case AppRoutes.checkoutPayment:
        page = const PaymentScreen();
        break;
      case AppRoutes.checkoutReview:
        page = const ReviewOrderScreen();
        break;
      case AppRoutes.orderSuccess:
        page = OrderSuccessScreen(order: settings.arguments as Order);
        break;
      case AppRoutes.orders:
        page = const MyOrdersScreen();
        break;
      // ---- Phase 2 -------------------------------------------------------
      case AppRoutes.orderDetails:
        page = OrderDetailsScreen(orderId: _id(settings));
        break;
      case AppRoutes.trackOrder:
        page = TrackOrderScreen(orderId: _id(settings));
        break;
      case AppRoutes.exchangeSelect:
        page = ExchangeReturnSelectScreen(orderId: _id(settings));
        break;
      case AppRoutes.exchangeReason:
        page = ExchangeReturnReasonScreen(orderId: _id(settings));
        break;
      case AppRoutes.exchangeDetails:
        page = ExchangeReturnDetailsScreen(orderId: _id(settings));
        break;
      case AppRoutes.exchangeReview:
        page = ExchangeReturnReviewScreen(orderId: _id(settings));
        break;
      case AppRoutes.exchangeSuccess:
        page = ExchangeReturnSuccessScreen(requestId: _id(settings));
        break;
      case AppRoutes.exchangeStatus:
        page = ExchangeReturnStatusScreen(requestId: _id(settings));
        break;
      case AppRoutes.exchangeCompleted:
        page = ExchangeCompletedScreen(requestId: _id(settings));
        break;
      case AppRoutes.returnRefunded:
        page = ReturnRefundedScreen(requestId: _id(settings));
        break;
      case AppRoutes.myExchangesReturns:
        page = const MyExchangesReturnsScreen();
        break;
      // ---- Phase 3 -------------------------------------------------------
      case AppRoutes.profile:
        page = const ProfileScreen();
        break;
      case AppRoutes.wallet:
        page = const WalletScreen();
        break;
      case AppRoutes.wishlist:
        page = const WishlistScreen();
        break;
      case AppRoutes.savedAddresses:
        page = const SavedAddressesScreen();
        break;
      case AppRoutes.myCoupons:
        page = const MyCouponsScreen();
        break;
      case AppRoutes.helpSupport:
        page = const HelpSupportScreen();
        break;
      case AppRoutes.combos:
        page = const CombosScreen();
        break;
      case AppRoutes.comboDetails:
        page = ComboDetailsScreen(comboId: _id(settings));
        break;
      case AppRoutes.supportTickets:
        page = const SupportTicketsScreen();
        break;
      case AppRoutes.supportThread:
        page = SupportThreadScreen(ticketId: _id(settings));
        break;
      case AppRoutes.contactUs:
        page = const ContactUsScreen();
        break;
      case AppRoutes.login:
        page = const LoginScreen();
        break;
      case AppRoutes.otpVerification:
        page = const OtpVerificationScreen();
        break;
      case AppRoutes.register:
        page = const RegisterScreen();
        break;
      case AppRoutes.forgotPassword:
        page = const ForgotPasswordScreen();
        break;
      case AppRoutes.resetPassword:
        page = const ResetPasswordScreen();
        break;
      case AppRoutes.passwordResetSuccess:
        page = const PasswordResetSuccessScreen();
        break;
      case AppRoutes.notifications:
        page = const NotificationsScreen();
        break;
      case AppRoutes.notificationDetails:
        page = NotificationDetailsScreen(notificationId: _id(settings));
        break;
      // ---- Search & categories (14–17) ------------------------------------
      case AppRoutes.search:
        page = const SearchScreen();
        break;
      case AppRoutes.searchResults:
        page = SearchResultsScreen(query: _id(settings));
        break;
      case AppRoutes.category:
        page = CategoryScreen(
          args: settings.arguments is CategoryArgs
              ? settings.arguments as CategoryArgs
              : CategoryArgs.menTshirts,
        );
        break;
      // ---- Product support (19–22) ----------------------------------------
      case AppRoutes.sizeGuide:
        page = SizeGuideScreen(
          args: settings.arguments is SizeGuideArgs
              ? settings.arguments as SizeGuideArgs
              : const SizeGuideArgs(),
        );
        break;
      case AppRoutes.productReviews:
        page = ProductReviewsScreen(product: settings.arguments as Product);
        break;
      case AppRoutes.writeReview:
        page = WriteReviewScreen(product: settings.arguments as Product);
        break;
      case AppRoutes.deliveryAvailability:
        page = DeliveryAvailabilityScreen(
          args: settings.arguments as DeliveryArgs,
        );
        break;
      // ---- Orders, returns, payments & seller (23–28) ---------------------
      case AppRoutes.sellerDetails:
        page = const SellerDetailsScreen();
        break;
      case AppRoutes.sellerPolicy:
        page = SellerPolicyScreen(
          policyId: settings.arguments is SellerPolicyId
              ? settings.arguments as SellerPolicyId
              : SellerPolicyId.returns,
        );
        break;
      case AppRoutes.paymentFailed:
        page = PaymentFailedScreen(orderId: _id(settings));
        break;
      case AppRoutes.cancelOrder:
        page = CancelOrderScreen(orderId: _id(settings));
        break;
      case AppRoutes.orderCancelled:
        page = OrderCancelledScreen(orderId: _id(settings));
        break;
      case AppRoutes.cancellationDetails:
        page = CancellationSuccessfulScreen(orderId: _id(settings));
        break;
      case AppRoutes.returnRequest:
        page = ReturnRequestScreen(
          args: settings.arguments is ReturnRequestArgs
              ? settings.arguments as ReturnRequestArgs
              : ReturnRequestArgs(orderId: _id(settings)),
        );
        break;
      default:
        page = const ShopScreen();
    }
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }

  /// Order / request id argument ('' when missing → screens show not-found).
  static String _id(RouteSettings s) =>
      s.arguments is String ? s.arguments as String : '';
}
