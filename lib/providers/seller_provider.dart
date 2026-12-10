import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Follow state for the seller (Seller Details), persisted on this device.
class SellerProvider extends ChangeNotifier {
  static const _key = 'nexstylo_seller_following_v1';

  bool _following = false;
  bool get following => _following;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _following = prefs.getBool(_key) ?? false;
    notifyListeners();
  }

  Future<void> toggleFollow() async {
    _following = !_following;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, _following);
  }
}
