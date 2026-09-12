import 'dart:io';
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
    final cleanPath = raw.replaceFirst('file://', '');
    if (raw.startsWith('assets/') ||
        raw.startsWith('asset://') ||
        raw.startsWith('file://') ||
        raw.startsWith('content://') ||
        raw.startsWith('/data/') ||
        raw.startsWith('/storage/') ||
        raw.startsWith('/var/') ||
        raw.startsWith('/private/') ||
        RegExp(r'^[a-zA-Z]:[/\\]').hasMatch(raw) ||
        File(cleanPath).existsSync()) {
      return raw;
    }

    // If path starts with /files/ or files/, route to ApiEndpoints.baseUrl
    if (raw.startsWith('/files/')) {
      return '${ApiEndpoints.baseUrl}$raw';
    }
    if (raw.startsWith('files/')) {
      return '${ApiEndpoints.baseUrl}/$raw';
    }

    if (raw.startsWith('/')) {
      return '$baseUrl$raw';
    }

    // If it doesn't look like a path (no dots or slashes), check if it's a file ID or keyword
    if (!raw.contains('.') && !raw.contains('/')) {
      final lower = raw.toLowerCase();
      if (keywords.contains(lower) ||
          lower == 'null' ||
          lower == 'undefined' ||
          lower == 'none') {
        return '';
      }
      // Numeric ID, UUID, hash, or alphanumeric file ID
      if (RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(raw)) {
        return '${ApiEndpoints.baseUrl}/files/$raw';
      }
      return '';
    }

    return '$baseUrl/$raw';
  }
}
