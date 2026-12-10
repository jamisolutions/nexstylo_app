/// Named route constants. The route generator lives in [AppRouter]
/// (app_router.dart) and is wired in app.dart.
class AppRoutes {
  AppRoutes._();

  static const String shop = '/shop';
  static const String productDetails = '/product';
  static const String cart = '/cart';
  static const String checkoutAddress = '/checkout/address';
  static const String checkoutPayment = '/checkout/payment';
  static const String checkoutReview = '/checkout/review';
  static const String orderSuccess = '/order-success';
  static const String orders = '/orders';

  // Phase 2 — order details, tracking, exchanges & returns.
  static const String orderDetails = '/orders/details'; // arg: order id
  static const String trackOrder = '/orders/track'; // arg: order id
  static const String exchangeSelect = '/exchange-return/select'; // order id
  static const String exchangeReason = '/exchange-return/reason';
  static const String exchangeDetails = '/exchange-return/details';
  static const String exchangeReview = '/exchange-return/review';
  static const String exchangeSuccess = '/exchange-return/success'; // req id
  static const String exchangeStatus = '/exchange-return/status'; // req id
  static const String exchangeCompleted = '/exchange-return/completed';
  static const String returnRefunded = '/exchange-return/refunded';
  static const String myExchangesReturns = '/exchange-return/history';

  // Phase 3 — account, wallet, support, auth and notifications.
  static const String profile = '/profile';
  static const String wallet = '/wallet';
  static const String wishlist = '/wishlist';
  static const String savedAddresses = '/addresses';
  static const String myCoupons = '/coupons';
  static const String helpSupport = '/help';
  static const String contactUs = '/contact';
  static const String combos = '/combos';
  static const String comboDetails = '/combo-details';
  static const String supportTickets = '/support/tickets';
  static const String supportThread = '/support/thread'; // arg: ticket id
  static const String login = '/auth/login';
  static const String otpVerification = '/auth/otp';
  static const String register = '/auth/register';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String passwordResetSuccess = '/auth/reset-success';
  static const String notifications = '/notifications';
  static const String notificationDetails = '/notifications/details'; // id

  // Search & category browsing (screens 14–17).
  static const String search = '/search';
  static const String searchResults = '/search/results'; // arg: query String
  static const String category = '/category'; // arg: CategoryArgs

  // Product support screens (19–22).
  static const String sizeGuide = '/size-guide'; // arg: SizeGuideArgs?
  static const String productReviews = '/product/reviews'; // arg: Product
  static const String writeReview = '/product/reviews/write'; // arg: Product
  static const String deliveryAvailability =
      '/product/delivery'; // DeliveryArgs

  // Orders, returns, payments & seller (screens 23–28).
  static const String sellerDetails = '/seller';
  static const String sellerPolicy = '/seller/policy'; // SellerPolicyId
  static const String paymentFailed = '/payment/failed'; // order id
  static const String cancelOrder = '/orders/cancel'; // order id
  static const String orderCancelled = '/orders/cancelled'; // order id
  static const String cancellationDetails =
      '/orders/cancellation'; // order id (Cancellation Successful)
  static const String returnRequest = '/orders/return'; // ReturnRequestArgs

  /// Authentication screens (no bottom navigation; skipped after sign-in).
  static const Set<String> authRoutes = {
    login,
    otpVerification,
    register,
    forgotPassword,
    resetPassword,
    passwordResetSuccess,
  };

  /// The four draft steps (removed from the stack after submission).
  static const Set<String> exchangeDraftSteps = {
    exchangeSelect,
    exchangeReason,
    exchangeDetails,
    exchangeReview,
  };
}
