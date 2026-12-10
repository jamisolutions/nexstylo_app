import 'package:intl/intl.dart';

/// Money is stored everywhere as integer **paise** to avoid floating point
/// errors. These helpers convert paise -> formatted Indian Rupee strings.
class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _inr = NumberFormat.decimalPattern('en_IN');

  /// 149900 (paise) -> "₹1,499"
  static String fromPaise(int paise) {
    final rupees = (paise / 100).round();
    return '₹${_inr.format(rupees)}';
  }

  /// 149900 (paise) -> "1,499" (no symbol)
  static String plain(int paise) {
    final rupees = (paise / 100).round();
    return _inr.format(rupees);
  }

  /// Rupees (int) -> paise. Convenience for mock data authoring.
  static int rupeesToPaise(num rupees) => (rupees * 100).round();
}
