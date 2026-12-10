import '../core/network/api_client.dart';
import '../models/api/media_dtos.dart';

/// Public `GET trending-videos` → `{success,count,data:[{_id,videoKey,
/// linkedProduct:{product_id,name,mainimage}|null}]}` ordered by `order`.
/// Purely cosmetic, so failures yield an empty list.
class TrendingApi {
  TrendingApi._();

  static Future<List<ApiTrendingVideo>> videos({ApiClient? api}) async {
    try {
      final res = await (api ?? ApiClient.instance).get('trending-videos');
      return trendingVideosFromResponse(res.body)
          .where((v) => v.videoKey.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
