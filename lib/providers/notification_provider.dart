import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/mock_notifications.dart';
import '../models/notification_model.dart';

/// Local in-app notification feed (no push service). Read state and the
/// feed's seed time are persisted so relative timestamps age naturally.
class NotificationProvider extends ChangeNotifier {
  static const _prefsKey = 'nexstylo_notifications_v1';

  final List<AppNotification> _seeded = buildMockNotifications();
  final List<AppNotification> _raised = [];
  final Set<String> _read = {};
  DateTime _seedTime = DateTime.now();
  NotificationCategory? _filter;

  NotificationProvider() {
    _read.addAll(
      _seeded.map((n) => n.id).where((id) => !kInitiallyUnread.contains(id)),
    );
  }

  NotificationCategory? get filter => _filter;

  DateTime timeOf(AppNotification n) =>
      n.createdAt ?? _seedTime.subtract(n.age);

  /// Every notification, newest first.
  List<AppNotification> get all {
    final list = [..._raised, ..._seeded];
    list.sort((a, b) => timeOf(b).compareTo(timeOf(a)));
    return list;
  }

  List<AppNotification> get visible =>
      _filter == null ? all : all.where((n) => n.category == _filter).toList();

  int countFor(NotificationCategory? c) =>
      c == null ? all.length : all.where((n) => n.category == c).length;

  bool isRead(String id) => _read.contains(id);

  int get unreadCount => all.where((n) => !_read.contains(n.id)).length;

  AppNotification? byId(String id) {
    for (final n in all) {
      if (n.id == id) return n;
    }
    return null;
  }

  void setFilter(NotificationCategory? c) {
    if (c == _filter) return;
    _filter = c;
    notifyListeners();
  }

  void markRead(String id) {
    if (_read.add(id)) {
      notifyListeners();
      _persist();
    }
  }

  void markAllRead() {
    final before = _read.length;
    _read.addAll(all.map((n) => n.id));
    if (_read.length != before) {
      notifyListeners();
      _persist();
    }
  }

  /// Raises a local notification (e.g. after a profile edit).
  void raise(AppNotification n) {
    _raised.insert(0, n);
    notifyListeners();
    _persist();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) {
      await _persist(); // fixes the seed time on first launch
      return;
    }
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _seedTime = DateTime.parse(j['seedTime'] as String);
      _read
        ..clear()
        ..addAll((j['read'] as List).cast<String>());
      _raised
        ..clear()
        ..addAll(
          ((j['raised'] as List?) ?? []).map(
            (n) => AppNotification.fromJson(n as Map<String, dynamic>),
          ),
        );
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode({
        'seedTime': _seedTime.toIso8601String(),
        'read': _read.toList(),
        'raised': _raised.take(20).map((n) => n.toJson()).toList(),
      }),
    );
  }
}
