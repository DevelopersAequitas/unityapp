import 'package:unity/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:unity/features/settings/data/datasources/settings_remote_data_source.dart';
import 'package:unity/features/settings/domain/entities/app_settings.dart';
import 'package:unity/features/settings/domain/repositories/settings_repository.dart';

/// Implementation of [SettingsRepository] aggregating local and remote data sources.
class SettingsRepositoryImpl implements SettingsRepository {
  final SettingsLocalDataSource localDataSource;
  final SettingsRemoteDataSource remoteDataSource;

  SettingsRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
  });

  @override
  Future<AppSettings> getSettings() async {
    // 1. Fetch remote notification preferences (from API)
    final remotePrefs = await remoteDataSource.getNotificationPreferences();

    // 2. Fetch local device preferences (from SharedPreferences)
    final localSettings = await localDataSource.getSettings();

    // 3. Construct unified AppSettings entity
    return AppSettings(
      pushEnabled: remotePrefs.pushEnabled,
      emailEnabled: remotePrefs.emailEnabled,
      chatEnabled: remotePrefs.chatEnabled,
      eventEnabled: remotePrefs.eventEnabled,
      circleEnabled: remotePrefs.circleEnabled,
      businessEnabled: remotePrefs.businessEnabled,
      campaignEnabled: remotePrefs.campaignEnabled,
      quietHoursStart: remotePrefs.quietHoursStart,
      quietHoursEnd: remotePrefs.quietHoursEnd,
      config: remotePrefs.config,
      notificationSound: localSettings.notificationSound,
      autoUpdateApp: localSettings.autoUpdateApp,
      allowUpdatesOverAnyNetwork: localSettings.allowUpdatesOverAnyNetwork,
      notifyUpdateAvailable: localSettings.notifyUpdateAvailable,
    );
  }

  @override
  Future<void> updateNotificationPreference({
    required String key,
    required bool value,
    required AppSettings currentSettings,
  }) async {
    final updatedMap = <String, dynamic>{
      'push_enabled': key == 'push_enabled' ? value : currentSettings.pushEnabled,
      'email_enabled': key == 'email_enabled' ? value : currentSettings.emailEnabled,
      'chat_enabled': key == 'chat_enabled' ? value : currentSettings.chatEnabled,
      'event_enabled': key == 'event_enabled' ? value : currentSettings.eventEnabled,
      'circle_enabled': key == 'circle_enabled' ? value : currentSettings.circleEnabled,
      'business_enabled': key == 'business_enabled' ? value : currentSettings.businessEnabled,
      'campaign_enabled': key == 'campaign_enabled' ? value : currentSettings.campaignEnabled,
      'quiet_hours_start': _formatHourMinute(currentSettings.quietHoursStart),
      'quiet_hours_end': _formatHourMinute(currentSettings.quietHoursEnd),
      if (currentSettings.config != null) 'config': currentSettings.config,
    };

    await remoteDataSource.updateNotificationPreferences(updatedMap);
  }

  @override
  Future<void> updateQuietHours({
    required String? startTime,
    required String? endTime,
    required AppSettings currentSettings,
  }) async {
    final updatedMap = <String, dynamic>{
      'push_enabled': currentSettings.pushEnabled,
      'email_enabled': currentSettings.emailEnabled,
      'chat_enabled': currentSettings.chatEnabled,
      'event_enabled': currentSettings.eventEnabled,
      'circle_enabled': currentSettings.circleEnabled,
      'business_enabled': currentSettings.businessEnabled,
      'campaign_enabled': currentSettings.campaignEnabled,
      'quiet_hours_start': _formatHourMinute(startTime),
      'quiet_hours_end': _formatHourMinute(endTime),
      if (currentSettings.config != null) 'config': currentSettings.config,
    };

    await remoteDataSource.updateNotificationPreferences(updatedMap);
  }

  static String? _formatHourMinute(String? val) {
    if (val == null || val.trim().isEmpty) return null;
    final parts = val.trim().split(':');
    if (parts.length >= 2) {
      final h = parts[0].padLeft(2, '0');
      final m = parts[1].padLeft(2, '0');
      return '$h:$m';
    }
    return val;
  }

  @override
  Future<void> updateLocalSetting({
    required String key,
    required bool value,
  }) async {
    switch (key) {
      case 'notificationSound':
        await localDataSource.setNotificationSound(value);
        break;
      case 'autoUpdateApp':
        await localDataSource.setAutoUpdateApp(value);
        break;
      case 'allowUpdatesOverAnyNetwork':
        await localDataSource.setAllowUpdatesOverAnyNetwork(value);
        break;
      case 'notifyUpdateAvailable':
        await localDataSource.setNotifyUpdateAvailable(value);
        break;
    }
  }
}
