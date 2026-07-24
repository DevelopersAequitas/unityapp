import 'package:unity/features/settings/domain/entities/app_settings.dart';

/// Abstract contract for Settings repository.
abstract class SettingsRepository {
  Future<AppSettings> getSettings();
  Future<void> updateNotificationSound(bool value);
  Future<void> updateRequirementAlerts(bool value);
  Future<void> updateTimelineAlerts(bool value);
  Future<void> updateChatAlerts(bool value);
  Future<void> updateMobileNumberPrivacy(bool value);
  Future<void> updateEmailIdPrivacy(bool value);
  Future<void> updateAutoUpdateApp(bool value);
  Future<void> updateAllowUpdatesOverAnyNetwork(bool value);
  Future<void> updateNotifyUpdateAvailable(bool value);
}
