class DateTimeUtils {
  /// Parses a datetime string from the backend/cache and forces it to be a UTC DateTime.
  /// If the string does not have timezone information, it is assumed to be UTC.
  static DateTime parseToUtc(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) {
      return DateTime.now().toUtc();
    }

    var cleanStr = dateStr.trim();
    final hasUtcZ = cleanStr.endsWith('Z');
    final hasPlusOffset = cleanStr.contains('+');
    final hasMinusOffset = RegExp(r'-\d{2}:?\d{2}$').hasMatch(cleanStr);

    if (!hasUtcZ && !hasPlusOffset && !hasMinusOffset) {
      if (cleanStr.contains(' ')) {
        cleanStr = cleanStr.replaceFirst(' ', 'T');
      }
      cleanStr = '${cleanStr}Z';
    }

    try {
      return DateTime.parse(cleanStr).toUtc();
    } catch (e) {
      try {
        return DateTime.parse(dateStr).toUtc();
      } catch (_) {
        return DateTime.now().toUtc();
      }
    }
  }

  /// Parses a nullable datetime string and forces it to be a UTC DateTime.
  static DateTime? parseNullableToUtc(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return null;
    try {
      return parseToUtc(dateStr);
    } catch (_) {
      return null;
    }
  }
}
