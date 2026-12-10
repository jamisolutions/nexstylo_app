import '../config/app_config.dart';

/// What a media value points at.
enum MediaKind { none, image, video }

/// Video extensions the app can play. GIF is deliberately **not** here — it
/// is rendered as an image.
const Set<String> kVideoExtensions = {'mp4', 'webm', 'ogg', 'mov', 'm4v'};

/// Image extensions recognised as images (anything else that is not a video
/// is still *attempted* as an image, with an error fallback).
const Set<String> kImageExtensions = {
  'jpg',
  'jpeg',
  'png',
  'webp',
  'gif',
  'avif',
  'bmp',
  'svg',
};

final RegExp _absoluteUrl = RegExp(r'^https?://', caseSensitive: false);

/// Converts any API media value into a displayable absolute URL.
///
/// Accepts a bare S3 key (`products/a.jpg`), a relative path (`/products/a.jpg`),
/// an absolute http(s) URL, or a historical double-prefixed value
/// (`BASE/BASE/key.jpg`). Returns `''` for null, empty, non-string values, or
/// when a bare key cannot be resolved because [baseUrl] is not configured —
/// callers should show a fallback for `''`.
///
/// [baseUrl] defaults to [AppConfig.imageBaseUrl]; it is a parameter so the
/// logic is testable.
String buildImageUrl(dynamic value, {String? baseUrl}) {
  if (value is! String) return '';
  var v = value.trim();
  if (v.isEmpty || v == 'null' || v == 'undefined') return '';

  final base = _trimTrailingSlashes((baseUrl ?? AppConfig.imageBaseUrl).trim());

  if (base.isNotEmpty) {
    // Collapse any repeated base prefix: BASE/BASE/key -> BASE/key.
    final doubled = '$base/$base/';
    while (v.startsWith(doubled)) {
      v = v.substring(base.length + 1);
    }
  }

  if (_absoluteUrl.hasMatch(v)) {
    return Uri.tryParse(v)?.hasAuthority == true ? v : '';
  }

  // Protocol-relative URL (//cdn.example.com/x.jpg). Requires a dotted host
  // so sloppy keys like `///p/a.jpg` or `//p/a.jpg` are treated as keys.
  if (RegExp(r'^//[^/.]+\.[^/]+(/|$)').hasMatch(v)) {
    final url = 'https:$v';
    return Uri.tryParse(url)?.hasAuthority == true ? url : '';
  }

  // Bare key / relative path: needs the configured base.
  if (base.isEmpty) return '';
  final key = v.replaceFirst(RegExp(r'^/+'), '');
  if (key.isEmpty) return '';
  final url = '$base/$key';
  return Uri.tryParse(url)?.hasAuthority == true ? url : '';
}

/// Lower-cased file extension of a URL/key, ignoring query and fragment.
String mediaExtension(String value) {
  var path = value.trim();
  final cut = path.indexOf(RegExp(r'[?#]'));
  if (cut >= 0) path = path.substring(0, cut);
  final slash = path.lastIndexOf('/');
  final name = slash >= 0 ? path.substring(slash + 1) : path;
  final dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) return '';
  return name.substring(dot + 1).toLowerCase();
}

/// True when [value] (key or URL) names a supported video file.
bool isVideoMedia(dynamic value) =>
    value is String && kVideoExtensions.contains(mediaExtension(value));

/// Classifies an API media value. Unknown extensions are treated as images
/// (the image widget shows a fallback if decoding fails).
MediaKind mediaKindOf(dynamic value) {
  if (value is! String || value.trim().isEmpty) return MediaKind.none;
  return isVideoMedia(value) ? MediaKind.video : MediaKind.image;
}

/// Returns the first non-empty value among [values] as a raw string, e.g.
/// `firstMedia(b.mobileBanner, b.webBanner)` for mobile-first banners.
String firstMedia(Iterable<dynamic> values) {
  for (final v in values) {
    if (v is String && v.trim().isNotEmpty) return v.trim();
  }
  return '';
}

String _trimTrailingSlashes(String s) => s.replaceFirst(RegExp(r'/+$'), '');
