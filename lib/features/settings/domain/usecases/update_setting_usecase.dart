import 'package:unity/features/settings/domain/repositories/settings_repository.dart';

enum SettingKey {
  notificationSound,
  requirementAlerts,
  timelineAlerts,
  chatAlerts,
  mobileNumberPrivacy,
  emailIdPrivacy,
  autoUpdateApp,
  allowUpdatesOverAnyNetwork,
  notifyUpdateAvailable,
}

/// Single-responsibility UseCase to update a specific app setting flag.
class UpdateSettingUseCase {
  final SettingsRepository repository;

  UpdateSettingUseCase(this.repository);

  Future<void> call(SettingKey key, bool value) async {
    switch (key) {
      case SettingKey.notificationSound:
        await repository.updateNotificationSound(value);
        break;
      case SettingKey.requirementAlerts:
        await repository.updateRequirementAlerts(value);
        break;
      case SettingKey.timelineAlerts:
        await repository.updateTimelineAlerts(value);
        break;
      case SettingKey.chatAlerts:
        await repository.updateChatAlerts(value);
        break;
      case SettingKey.mobileNumberPrivacy:
        await repository.updateMobileNumberPrivacy(value);
        break;
      case SettingKey.emailIdPrivacy:
        await repository.updateEmailIdPrivacy(value);
        break;
      case SettingKey.autoUpdateApp:
        await repository.updateAutoUpdateApp(value);
        if (!value) {
          await repository.updateAllowUpdatesOverAnyNetwork(false);
        }
        break;
      case SettingKey.allowUpdatesOverAnyNetwork:
        await repository.updateAllowUpdatesOverAnyNetwork(value);
        break;
      case SettingKey.notifyUpdateAvailable:
        await repository.updateNotifyUpdateAvailable(value);
        break;
    }
  }
}
