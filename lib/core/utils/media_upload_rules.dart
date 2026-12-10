import 'media_url.dart';

/// Client-side upload limits mirrored from the web frontend.
class MediaUploadRules {
  MediaUploadRules._();

  /// `PUT /update-user` multipart field `profile`.
  static const Set<String> profileExtensions = {'jpg', 'jpeg', 'png', 'webp'};
  static const int profileMaxBytes = 1024 * 1024; // 1 MB

  /// `POST /create-support-ticket` image limit.
  static const int supportMaxImages = 3;

  /// Returns an error message, or null when the file is acceptable.
  static String? validateProfileImage(String fileName, int sizeBytes) {
    if (!profileExtensions.contains(mediaExtension(fileName))) {
      return 'Please choose a JPG, PNG or WebP image.';
    }
    if (sizeBytes > profileMaxBytes) {
      return 'Image must be 1 MB or smaller.';
    }
    return null;
  }

  /// Returns an error message, or null when [count] images are allowed.
  static String? validateSupportImageCount(int count) =>
      count > supportMaxImages
      ? 'You can attach up to $supportMaxImages images.'
      : null;
}
