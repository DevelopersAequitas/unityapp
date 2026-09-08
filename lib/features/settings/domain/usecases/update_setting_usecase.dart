import 'package:unity/features/settings/domain/entities/app_settings.dart';
import 'package:unity/features/settings/domain/repositories/settings_repository.dart';

enum SettingKey {
  // Remote notification preferences
  pushEnabled,
  emailEnabled,
  chatEnabled,
  eventEnabled,
  circleEnabled,
  businessEnabled,
  campaignEnabled,

  // Local device settings
  notificationSound,
  autoUpdateApp,
  allowUpdatesOverAnyNetwork,
  notifyUpdateAvailable,
}

/// Single-responsibility UseCase to update a setting/preference.
class UpdateSettingUseCase {
  final SettingsRepository repository;

  UpdateSettingUseCase(this.repository);

  Future<void> call({
    required SettingKey key,
    required bool value,
    required AppSettings currentSettings,
  }) async {
    switch (key) {
      case SettingKey.pushEnabled:
        await repository.updateNotificationPreference(
          key: 'push_enabled',
          value: value,
          currentSettings: currentSettings,
        );
        break;
      case SettingKey.emailEnabled:
        await repository.updateNotificationPreference(
          key: 'email_enabled',
          value: value,
          currentSettings: currentSettings,
        );
        break;
      case SettingKey.chatEnabled:
        await repository.updateNotificationPreference(
          key: 'chat_enabled',
          value: value,
          currentSettings: currentSettings,
        );
        break;
      case SettingKey.eventEnabled:
        await repository.updateNotificationPreference(
          key: 'event_enabled',
          value: value,
          currentSettings: currentSettings,
        );
        break;
      case SettingKey.circleEnabled:
        await repository.updateNotificationPreference(
          key: 'circle_enabled',
          value: value,
          currentSettings: currentSettings,
        );
        break;
      case SettingKey.businessEnabled:
        await repository.updateNotificationPreference(
          key: 'business_enabled',
          value: value,
          currentSettings: currentSettings,
        );
        break;
      case SettingKey.campaignEnabled:
        await repository.updateNotificationPreference(
          key: 'campaign_enabled',
          value: value,
          currentSettings: currentSettings,
        );
        break;
      case SettingKey.notificationSound:
        await repository.updateLocalSetting(
          key: 'notificationSound',
          value: value,
        );
        break;
      case SettingKey.autoUpdateApp:
        await repository.updateLocalSetting(
          key: 'autoUpdateApp',
          value: value,
        );
        if (!value) {
          await repository.updateLocalSetting(
            key: 'allowUpdatesOverAnyNetwork',
            value: false,
          );
        }
        break;
      case SettingKey.allowUpdatesOverAnyNetwork:
        await repository.updateLocalSetting(
          key: 'allowUpdatesOverAnyNetwork',
          value: value,
        );
        break;
      case SettingKey.notifyUpdateAvailable:
        await repository.updateLocalSetting(
          key: 'notifyUpdateAvailable',
          value: value,
        );
        break;
    }
  }
}
