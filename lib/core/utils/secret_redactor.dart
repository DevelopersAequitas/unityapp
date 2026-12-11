/// Masks credentials (bearer tokens, FCM tokens, ...) before they are written
/// to any log.
///
/// `debugPrint` / `print` still emit to logcat in **release** builds, so a raw
/// token must never be interpolated into a log line. Use [mask] instead.
class SecretRedactor {
  SecretRedactor._();

  /// Returns a log-safe representation: the last four characters and the
  /// length. Secrets of eight characters or fewer are fully hidden.
  static String mask(String? secret) {
    final value = secret?.trim() ?? '';
    if (value.isEmpty) return '<none>';
    if (value.length <= 8) return '***';
    return '***${value.substring(value.length - 4)} (len=${value.length})';
  }
}
