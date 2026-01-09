class StringUtils {
  /// Capitalize only the first letter of the string, leaving the rest unchanged.
  static String capitalizeFirstLetter(String? input) {
    if (input == null) return '';
    final value = input.trim();
    if (value.isEmpty) return '';
    if (value.length == 1) return value.toUpperCase();
    return value[0].toUpperCase() + value.substring(1);
  }

  /// Capitalize the first letter of each word.
  /// Words are split on whitespace; multiple spaces are preserved.
  static String capitalizeEachWord(String? input) {
    if (input == null) return '';
    final value = input.trim();
    if (value.isEmpty) return '';

    final buffer = StringBuffer();
    bool capitalizeNext = true;

    for (var i = 0; i < value.length; i++) {
      final char = value[i];
      if (char.trim().isEmpty) {
        buffer.write(char);
        capitalizeNext = true;
      } else {
        if (capitalizeNext) {
          buffer.write(char.toUpperCase());
          capitalizeNext = false;
        } else {
          buffer.write(char.toLowerCase());
        }
      }
    }

    return buffer.toString();
  }
}


