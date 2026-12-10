import 'package:flutter/foundation.dart';
import '../models/checkout_model.dart';

/// Outcome of a (simulated) payment attempt.
@immutable
class PaymentResult {
  final bool success;

  /// User-facing reason when [success] is false.
  final String? failureReason;

  const PaymentResult.success() : success = true, failureReason = null;
  const PaymentResult.failure(String reason)
    : success = false,
      failureReason = reason;
}

/// DEMO payment gateway. No real gateway is configured: nothing is charged
/// and no card number, PIN, password or OTP is ever collected or stored.
///
/// Every attempt succeeds unless [failNextPayment] is switched on (from the
/// clearly labelled demo controls on the Payment and Payment Failed
/// screens). The switch is one-shot: it is consumed by the next attempt.
class PaymentService {
  PaymentService._();

  /// Simulated gateway latency (set to zero in tests).
  static Duration delay = const Duration(milliseconds: 1200);

  /// Demo switch: make the next payment attempt fail.
  static final ValueNotifier<bool> failNextPayment = ValueNotifier(false);

  static const String bankDeclined =
      'Your bank declined the transaction. This could be due to '
      'insufficient balance, network issue, or a bank restriction.';

  static String _reasonFor(PaymentMethod method) => switch (method.id) {
    'upi' =>
      'The UPI request was declined or timed out. This could be due to '
          'insufficient balance, network issue, or a bank restriction.',
    'wallet' =>
      'The wallet payment could not be completed. Please check your '
          'balance and try again.',
    _ => bankDeclined,
  };

  /// Simulates charging [amountP] with [method].
  static Future<PaymentResult> charge({
    required PaymentMethod method,
    required int amountP,
  }) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (amountP <= 0) {
      return const PaymentResult.failure('Invalid payment amount.');
    }
    if (failNextPayment.value) {
      failNextPayment.value = false;
      return PaymentResult.failure(_reasonFor(method));
    }
    return const PaymentResult.success();
  }
}
