import 'package:unity/services/settings_preferences_service.dart';
import 'package:unity/features/settings/domain/entities/app_settings.dart';

/// Local DataSource for accessing and persisting user preferences via SettingsPreferencesService.
class SettingsLocalDataSource {
  Future<AppSettings> getSettings() async {
    final notificationSound =
        await SettingsPreferencesService.getNotificationSound();
    final requirementAlerts =
        await SettingsPreferencesService.getRequirementAlerts();
    final timelineAlerts =
        await SettingsPreferencesService.getTimelineAlerts();
    final chatAlerts = await SettingsPreferencesService.getChatAlerts();
    final mobileNumberPrivacy =
        await SettingsPreferencesService.getMobileNumberPrivacy();
    final emailIdPrivacy =
        await SettingsPreferencesService.getEmailIdPrivacy();
    final autoUpdateApp =
        await SettingsPreferencesService.getAutoUpdateApp();
    final allowUpdatesOverAnyNetwork =
        await SettingsPreferencesService.getAllowUpdatesOverAnyNetwork();
    final notifyUpdateAvailable =
        await SettingsPreferencesService.getNotifyUpdateAvailable();

    return AppSettings(
      notificationSound: notificationSound,
      requirementAlerts: requirementAlerts,
      timelineAlerts: timelineAlerts,
      chatAlerts: chatAlerts,
      mobileNumberPrivacy: mobileNumberPrivacy,
      emailIdPrivacy: emailIdPrivacy,
      autoUpdateApp: autoUpdateApp,
      allowUpdatesOverAnyNetwork: allowUpdatesOverAnyNetwork,
      notifyUpdateAvailable: notifyUpdateAvailable,
    );
  }

  Future<void> setNotificationSound(bool val) =>
      SettingsPreferencesService.setNotificationSound(val);

  Future<void> setRequirementAlerts(bool val) =>
      SettingsPreferencesService.setRequirementAlerts(val);

  Future<void> setTimelineAlerts(bool val) =>
      SettingsPreferencesService.setTimelineAlerts(val);

  Future<void> setChatAlerts(bool val) =>
      SettingsPreferencesService.setChatAlerts(val);

  Future<void> setMobileNumberPrivacy(bool val) =>
      SettingsPreferencesService.setMobileNumberPrivacy(val);

  Future<void> setEmailIdPrivacy(bool val) =>
      SettingsPreferencesService.setEmailIdPrivacy(val);

  Future<void> setAutoUpdateApp(bool val) =>
      SettingsPreferencesService.setAutoUpdateApp(val);

  Future<void> setAllowUpdatesOverAnyNetwork(bool val) =>
      SettingsPreferencesService.setAllowUpdatesOverAnyNetwork(val);

  Future<void> setNotifyUpdateAvailable(bool val) =>
      SettingsPreferencesService.setNotifyUpdateAvailable(val);
}
