import 'package:intl/intl.dart';

/// Date formatting helpers + the app's mock delivery-estimate logic.
class DateFormatter {
  DateFormatter._();

  static final DateFormat _dayMon = DateFormat('EEE, d MMM'); // Tue, 23 Sep
  static final DateFormat _fullDate = DateFormat(
    'dd MMM, yyyy',
  ); // 23 Sep, 2024
  static final DateFormat _dayTime = DateFormat(
    'd MMM, h:mm a',
  ); // 23 Sep, 9:41 AM

  static final DateFormat _time = DateFormat('hh:mm a'); // 09:41 AM
  static final DateFormat _dayMonYear = DateFormat('EEE, d MMM yyyy');

  static String dayMon(DateTime d) => _dayMon.format(d);

  /// "20 Sep 2024" (coupon validity, notification dates).
  static String dMonY(DateTime d) => DateFormat('d MMM yyyy').format(d);

  /// "20 Sep 2024 • 10:30 AM".
  static String dMonYTime(DateTime d) => '${dMonY(d)} • ${time(d)}';

  /// "Just now", "2 minutes ago", "1 hour ago", "3 days ago", "20 Sep 2024".
  static String relative(DateTime d, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(d);
    String unit(int n, String u) => '$n $u${n == 1 ? '' : 's'} ago';
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return unit(diff.inMinutes, 'minute');
    if (diff.inDays < 1) return unit(diff.inHours, 'hour');
    if (diff.inDays < 7) return unit(diff.inDays, 'day');
    if (diff.inDays < 28) return unit(diff.inDays ~/ 7, 'week');
    return dMonY(d);
  }

  /// "09:41 AM"
  static String time(DateTime d) => _time.format(d);

  /// "23 Sep, 2024 · 09:41 AM"
  static String dateTime(DateTime d) => '${fullDate(d)} · ${time(d)}';

  /// "Mon, 23 Sep · 09:41 AM"
  static String dayMonTime(DateTime d) => '${dayMon(d)} · ${time(d)}';

  /// "Wed, 24 Sep 2024"
  static String dayMonYear(DateTime d) => _dayMonYear.format(d);

  /// "23 Sep"
  static String shortDate(DateTime d) => DateFormat('d MMM').format(d);
  static String fullDate(DateTime d) => _fullDate.format(d);
  static String dayTime(DateTime d) => _dayTime.format(d);

  /// Estimated delivery window: 2–3 days from [from] (defaults to now).
  static DeliveryWindow estimate([DateTime? from]) {
    final base = from ?? DateTime.now();
    return DeliveryWindow(
      start: base.add(const Duration(days: 2)),
      end: base.add(const Duration(days: 3)),
    );
  }
}

class DeliveryWindow {
  final DateTime start;
  final DateTime end;
  const DeliveryWindow({required this.start, required this.end});

  /// "Tue, 23 Sep – Wed, 24 Sep"
  String get range =>
      '${DateFormatter.dayMon(start)} – ${DateFormatter.dayMon(end)}';

  /// Single date, e.g. for per-item "Delivery by Tue, 23 Sep".
  String get by => DateFormatter.dayMon(end);
}
