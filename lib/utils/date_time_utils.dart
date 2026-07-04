
class DateTimeUtils {
  /// Parses a UTC datetime string from the backend and converts it to local timezone.
  /// If the string is already formatted with timezone offset (e.g. ends with 'Z', '+', or '-'),
  /// it is parsed normally and converted to local.
  /// Otherwise, it is assumed to be UTC, formatted appropriately, and converted to local.
  static DateTime parseUtcToLocal(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return DateTime.now();

    var cleanStr = dateStr.trim();

    // If it doesn't have any timezone info, assume it's UTC
    final hasUtcZ = cleanStr.endsWith('Z');
    final hasPlusOffset = cleanStr.contains('+');
    final hasMinusOffset = RegExp(r'-\d{2}:?\d{2}$').hasMatch(cleanStr);

    if (!hasUtcZ && !hasPlusOffset && !hasMinusOffset) {
      // Replace space with 'T' if present
      if (cleanStr.contains(' ')) {
        cleanStr = cleanStr.replaceFirst(' ', 'T');
      }
      // Append 'Z' to force UTC parsing
      cleanStr = '${cleanStr}Z';
    }

    try {
      return DateTime.parse(cleanStr).toLocal();
    } catch (e) {
      try {
        return DateTime.parse(dateStr).toLocal();
      } catch (_) {
        return DateTime.now();
      }
    }
  }

  /// Parses a nullable UTC datetime string and converts it to local timezone.
  static DateTime? parseNullableUtcToLocal(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return null;
    try {
      return parseUtcToLocal(dateStr);
    } catch (_) {
      return null;
    }
  }
}
