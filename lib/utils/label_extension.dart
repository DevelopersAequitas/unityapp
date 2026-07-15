import 'package:unity/services/app_config_service.dart';

/// Extension to make translation convenient on any String
extension LabelTranslationExtension on String {
  /// Translates the string key using [AppConfigService].
  /// If no translation is found, it returns the string itself (which acts as the default).
  String get tr {
    return AppConfigService.instance.translate(this, this);
  }

  /// Translates the string key using [AppConfigService] with a specific custom fallback.
  String trWithFallback(String fallback) {
    return AppConfigService.instance.translate(this, fallback);
  }
}

/// Global helper function for translations
String tr(String key, [String? fallback]) {
  return AppConfigService.instance.translate(key, fallback);
}
