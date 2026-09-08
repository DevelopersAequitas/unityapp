import 'package:unity/services/settings_preferences_service.dart';
import 'package:unity/features/settings/domain/entities/app_settings.dart';

/// Local DataSource for accessing and persisting user preferences via SettingsPreferencesService.
class SettingsLocalDataSource {
  Future<AppSettings> getSettings() async {
    final notificationSound =
        await SettingsPreferencesService.getNotificationSound();
    final autoUpdateApp =
        await SettingsPreferencesService.getAutoUpdateApp();
    final allowUpdatesOverAnyNetwork =
        await SettingsPreferencesService.getAllowUpdatesOverAnyNetwork();
    final notifyUpdateAvailable =
        await SettingsPreferencesService.getNotifyUpdateAvailable();

    return AppSettings(
      notificationSound: notificationSound,
      autoUpdateApp: autoUpdateApp,
      allowUpdatesOverAnyNetwork: allowUpdatesOverAnyNetwork,
      notifyUpdateAvailable: notifyUpdateAvailable,
    );
  }

  Future<void> setNotificationSound(bool val) =>
      SettingsPreferencesService.setNotificationSound(val);

  Future<void> setAutoUpdateApp(bool val) =>
      SettingsPreferencesService.setAutoUpdateApp(val);

  Future<void> setAllowUpdatesOverAnyNetwork(bool val) =>
      SettingsPreferencesService.setAllowUpdatesOverAnyNetwork(val);

  Future<void> setNotifyUpdateAvailable(bool val) =>
      SettingsPreferencesService.setNotifyUpdateAvailable(val);
}
