import 'package:unity/core/constants/api_endpoints.dart';

class MediaUrlUtils {
  /// Base URL for resolving relative media paths returned by the API.
  static String get baseUrl {
    final uri = Uri.parse(ApiEndpoints.baseUrl);
    return '${uri.scheme}://${uri.authority}';
  }

  /// Converts relative media URLs to an absolute URL.
  ///
  /// Examples:
  /// - `/api/v1/files/abc` -> `https://peersunity.com/api/v1/files/abc`
  /// - `api/v1/files/abc` -> `https://peersunity.com/api/v1/files/abc`
  /// - `https://...` -> unchanged
  static String resolveMediaUrl(String? url) {
    String raw = (url ?? '').trim();
    if (raw.isEmpty) return '';

    // Convert http to https to fix Android cleartext HTTP traffic blocked issue
    if (raw.startsWith('http://')) {
      raw = raw.replaceFirst('http://', 'https://');
    }

    // List of keywords that represent icons/categories rather than actual image paths
    final keywords = [
      'project',
      'design',
      'flame',
      'nature',
      'book',
      'default',
    ];
    if (keywords.contains(raw.toLowerCase())) {
      return ''; // Return empty so UI can fall back to initials/icons
    }

    if (raw.startsWith('https://')) {
      final activeAuthority = Uri.parse(ApiEndpoints.baseUrl).authority;
      final uri = Uri.parse(raw);
      if ((uri.authority.contains('peersunity.com') ||
              uri.authority.contains('greenpreneur.in') ||
              uri.authority.contains('fempreneur.club') ||
              uri.authority.contains('peersglobal.com')) &&
          uri.authority != activeAuthority) {
        return raw.replaceFirst(RegExp('https?://${uri.authority}'), baseUrl);
      }
      return raw;
    }

    // Keep local asset and file URLs untouched.
    if (raw.startsWith('assets/') ||
        raw.startsWith('asset://') ||
        raw.startsWith('file://') ||
        raw.startsWith('/data/') ||
        raw.startsWith('/storage/') ||
        raw.startsWith('/var/') ||
        raw.startsWith('/private/')) {
      return raw;
    }

    if (raw.startsWith('/')) {
      return '$baseUrl$raw';
    }

    // If it doesn't look like a path (no dots or slashes), it's likely a keyword or a UUID file ID
    if (!raw.contains('.') && !raw.contains('/')) {
      if (raw.contains('-') && raw.length >= 32) {
        return '${ApiEndpoints.baseUrl}/files/$raw';
      }
      return '';
    }

    return '$baseUrl/$raw';
  }
}
