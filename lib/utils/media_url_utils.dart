class MediaUrlUtils {
  /// Base URL for resolving relative media paths returned by the API.
  static const String baseUrl = 'https://peersunity.com';

  /// Converts relative media URLs to an absolute URL.
  ///
  /// Examples:
  /// - `/api/v1/files/abc` -> `https://peersunity.com/api/v1/files/abc`
  /// - `api/v1/files/abc` -> `https://peersunity.com/api/v1/files/abc`
  /// - `https://...` -> unchanged
  static String resolveMediaUrl(String? url) {
    final raw = (url ?? '').trim();
    if (raw.isEmpty) return '';

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      if (raw.startsWith('http://peersunity.com')) {
        return raw.replaceFirst('http://', 'https://');
      }
      return raw;
    }

    // Keep local asset URLs untouched.
    if (raw.startsWith('assets/') || raw.startsWith('asset://')) {
      return raw;
    }

    if (raw.startsWith('/')) {
      return '$baseUrl$raw';
    }

    return '$baseUrl/$raw';
  }
}
