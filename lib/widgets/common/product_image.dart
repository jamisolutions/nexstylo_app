import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/media_url.dart';

/// Renders a product / media image with [BoxFit.cover] and a graceful
/// placeholder, so a missing or broken image never crashes the UI.
///
/// [assetPath] accepts any of:
/// * a bundled asset (`assets/...`) — shown with [Image.asset];
/// * an absolute http(s) URL, a bare S3 key or a relative path from the API —
///   resolved through [buildImageUrl] and shown with [Image.network]
///   (with a loading indicator).
///
/// Null-ish / empty / unresolvable values show [fallbackAsset] if given,
/// otherwise the neutral placeholder.
class ProductImage extends StatelessWidget {
  final String assetPath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Alignment alignment;

  /// Bundled asset shown when the image is missing or fails to load.
  final String? fallbackAsset;

  const ProductImage({
    super.key,
    required this.assetPath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.fallbackAsset,
  });

  /// Convenience for raw API values (`dynamic`, possibly null).
  factory ProductImage.fromApi(
    dynamic value, {
    Key? key,
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    Alignment alignment = Alignment.center,
    String? fallbackAsset,
  }) => ProductImage(
    key: key,
    assetPath: value is String ? value : '',
    width: width,
    height: height,
    fit: fit,
    alignment: alignment,
    fallbackAsset: fallbackAsset,
  );

  static bool _isAsset(String p) => p.startsWith('assets/');

  Widget _placeholder() => Container(
    width: width,
    height: height,
    color: AppColors.lightGrey,
    alignment: Alignment.center,
    child: const Icon(
      Icons.checkroom_rounded,
      color: AppColors.border,
      size: 40,
    ),
  );

  Widget _fallback() {
    final f = fallbackAsset;
    if (f == null || f.isEmpty) return _placeholder();
    return Image.asset(
      f,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      errorBuilder: (_, _, _) => _placeholder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final path = assetPath.trim();
    if (path.isEmpty) return _fallback();

    if (_isAsset(path)) {
      return Image.asset(
        path,
        width: width,
        height: height,
        fit: fit,
        alignment: alignment,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }

    final url = buildImageUrl(path);
    // Videos are not images — callers wanting playback use AppMedia.
    if (url.isEmpty || isVideoMedia(url)) return _fallback();

    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      alignment: alignment,
      gaplessPlayback: true,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          width: width,
          height: height,
          color: AppColors.lightGrey,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (_, _, _) => _fallback(),
    );
  }
}
