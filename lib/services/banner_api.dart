import '../core/network/api_client.dart';
import '../models/api/media_dtos.dart';

/// Public banner endpoints (`GET banners/...`). Failures are cosmetic, so the
/// callers fall back to bundled artwork.
class BannerApi {
  BannerApi._();

  /// `GET banners/login` → `data` is the banner, or null when none is set.
  static Future<BannerMedia?> loginBanner({ApiClient? api}) async {
    try {
      final res = await (api ?? ApiClient.instance).get('banners/login');
      final banner = loginBannerFromResponse(res.body);
      return banner == null || banner.isEmpty ? null : banner;
    } catch (_) {
      return null;
    }
  }

  /// `GET banners/home` → `{heroBanners, timelineBanners, genderCardBanners}`.
  static Future<HomeBanners> home({ApiClient? api}) async {
    try {
      final res = await (api ?? ApiClient.instance).get('banners/home');
      return homeBannersFromResponse(res.body);
    } catch (_) {
      return const HomeBanners();
    }
  }

  /// `GET banners/hero/men|women` → first enabled banner.
  static Future<BannerMedia?> hero({
    required bool women,
    ApiClient? api,
  }) async {
    try {
      final res = await (api ?? ApiClient.instance).get(
        women ? 'banners/hero/women' : 'banners/hero/men',
      );
      return heroBannerFromResponse(res.body);
    } catch (_) {
      return null;
    }
  }
}
