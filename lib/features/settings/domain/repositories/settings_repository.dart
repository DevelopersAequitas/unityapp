import 'package:unity/features/settings/domain/entities/app_settings.dart';

/// Abstract contract for Settings repository following Clean Architecture.
abstract class SettingsRepository {
  Future<AppSettings> getSettings();
  Future<void> updateNotificationPreference({
    required String key,
    required bool value,
    required AppSettings currentSettings,
  });
  Future<void> updateQuietHours({
    required String? startTime,
    required String? endTime,
    required AppSettings currentSettings,
  });
  Future<void> updateLocalSetting({
    required String key,
    required bool value,
  });
}
