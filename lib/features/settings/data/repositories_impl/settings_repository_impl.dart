import 'package:unity/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:unity/features/settings/domain/entities/app_settings.dart';
import 'package:unity/features/settings/domain/repositories/settings_repository.dart';

/// Implementation of [SettingsRepository] calling local data source.
class SettingsRepositoryImpl implements SettingsRepository {
  final SettingsLocalDataSource localDataSource;

  SettingsRepositoryImpl(this.localDataSource);

  @override
  Future<AppSettings> getSettings() async {
    return await localDataSource.getSettings();
  }

  @override
  Future<void> updateNotificationSound(bool value) async {
    await localDataSource.setNotificationSound(value);
  }

  @override
  Future<void> updateRequirementAlerts(bool value) async {
    await localDataSource.setRequirementAlerts(value);
  }

  @override
  Future<void> updateTimelineAlerts(bool value) async {
    await localDataSource.setTimelineAlerts(value);
  }

  @override
  Future<void> updateChatAlerts(bool value) async {
    await localDataSource.setChatAlerts(value);
  }

  @override
  Future<void> updateMobileNumberPrivacy(bool value) async {
    await localDataSource.setMobileNumberPrivacy(value);
  }

  @override
  Future<void> updateEmailIdPrivacy(bool value) async {
    await localDataSource.setEmailIdPrivacy(value);
  }

  @override
  Future<void> updateAutoUpdateApp(bool value) async {
    await localDataSource.setAutoUpdateApp(value);
  }

  @override
  Future<void> updateAllowUpdatesOverAnyNetwork(bool value) async {
    await localDataSource.setAllowUpdatesOverAnyNetwork(value);
  }

  @override
  Future<void> updateNotifyUpdateAvailable(bool value) async {
    await localDataSource.setNotifyUpdateAvailable(value);
  }
}
