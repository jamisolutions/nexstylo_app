import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Runtime configuration.
///
/// Values are read in this order:
///  1. the `.env` file at the project root (git-ignored; see `.env.example`),
///  2. `--dart-define=NAME=value`,
///  3. the built-in default.
///
/// Call [AppConfig.load] once in `main()` before `runApp`. Tests don't call it
/// and simply get the defaults.
///
/// Note: `.env` is bundled into the app as an asset, so anything in it can be
/// extracted from the APK/IPA. Put only client-safe values here (URLs, public
/// keys) — never server secrets.
class AppConfig {
  AppConfig._();

  static const String _defaultApiUrl = 'https://api-dev.nexstylo.com/api/';
  static const String _defaultImageUrl =
      'https://nexstylonew.s3.us-east-1.amazonaws.com';

  /// Loads `.env`. A missing/unreadable file is not an error (defaults apply).
  static Future<void> load() async {
    try {
      await dotenv.load(fileName: '.env');
    } catch (_) {
      // No .env bundled — fall back to dart-define / defaults.
    }
  }

  /// Reads [name] from `.env`, then `--dart-define`, else [fallback].
  static String _read(String name, String dartDefine, String fallback) {
    if (dotenv.isInitialized) {
      final v = dotenv.maybeGet(name)?.trim();
      if (v != null && v.isNotEmpty) return v;
    }
    return dartDefine.trim().isNotEmpty ? dartDefine : fallback;
  }

  /// Read any other key (future API keys etc.) from `.env`, e.g.
  /// `AppConfig.get('SOME_PUBLIC_KEY')`.
  static String get(String name, {String fallback = ''}) {
    final fromEnv = dotenv.isInitialized ? dotenv.maybeGet(name)?.trim() : null;
    if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;
    return fallback;
  }

  /// REST API base URL. Ends with `/`, so endpoint paths are appended without
  /// a leading slash.
  static String get apiBaseUrl => _read(
        'NEXSTYLO_API_URL',
        const String.fromEnvironment('NEXSTYLO_API_URL'),
        _defaultApiUrl,
      );

  /// Image / CDN base URL that bare S3 object keys are appended to.
  /// Flutter equivalent of the web frontend's `VITE_IMAGE_URL`.
  static String get imageBaseUrl => _read(
        'NEXSTYLO_IMAGE_URL',
        const String.fromEnvironment('NEXSTYLO_IMAGE_URL'),
        _defaultImageUrl,
      );

  /// Public India Post pincode lookup (address auto-fill). `.env` key kept as
  /// `VITE_PINCODE_API_URL` to match the web storefront.
  static String get pincodeApiUrl => _read(
        'VITE_PINCODE_API_URL',
        const String.fromEnvironment('VITE_PINCODE_API_URL'),
        'https://api.postalpincode.in/pincode',
      );

  static bool get hasImageBaseUrl => imageBaseUrl.trim().isNotEmpty;
}
