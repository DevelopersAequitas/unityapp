import 'package:shared_preferences/shared_preferences.dart';

/// Keys for app settings (General & Privacy). Stored in SharedPreferences.
class SettingsPreferencesService {
  static const _prefix = 'settings_';

  // General
  static const keyNotificationSound = '${_prefix}notification_sound';
  static const keyRequirementAlerts = '${_prefix}requirement_alerts';
  static const keyTimelineAlerts = '${_prefix}timeline_alerts';
  static const keyChatAlerts = '${_prefix}chat_alerts';

  // Privacy (profile visibility)
  static const keyMobileNumberPrivacy = '${_prefix}mobile_number_privacy';
  static const keyEmailIdPrivacy = '${_prefix}email_id_privacy';
  static const keySeenNotificationsCount = '${_prefix}seen_notifications_count';
  static const keyLastSeenNotificationId = '${_prefix}last_seen_notif_id';

  // App updates
  static const keyAutoUpdateApp = '${_prefix}auto_update_app';
  static const keyAllowUpdatesOverAnyNetwork = '${_prefix}allow_updates_any_network';
  static const keyNotifyUpdateAvailable = '${_prefix}notify_update_available';

  static SharedPreferences? _prefs;

  static Future<SharedPreferences> _getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  static Future<bool> getNotificationSound() async =>
      (await _getPrefs()).getBool(keyNotificationSound) ?? true;
  static Future<bool> getRequirementAlerts() async =>
      (await _getPrefs()).getBool(keyRequirementAlerts) ?? true;
  static Future<bool> getTimelineAlerts() async =>
      (await _getPrefs()).getBool(keyTimelineAlerts) ?? true;
  static Future<bool> getChatAlerts() async =>
      (await _getPrefs()).getBool(keyChatAlerts) ?? true;

  static Future<bool> getMobileNumberPrivacy() async =>
      (await _getPrefs()).getBool(keyMobileNumberPrivacy) ?? false;
  static Future<bool> getEmailIdPrivacy() async =>
      (await _getPrefs()).getBool(keyEmailIdPrivacy) ?? false;

  static Future<bool> getAutoUpdateApp() async =>
      (await _getPrefs()).getBool(keyAutoUpdateApp) ?? true;
  static Future<bool> getAllowUpdatesOverAnyNetwork() async =>
      (await _getPrefs()).getBool(keyAllowUpdatesOverAnyNetwork) ?? false;
  static Future<bool> getNotifyUpdateAvailable() async =>
      (await _getPrefs()).getBool(keyNotifyUpdateAvailable) ?? true;

  static Future<void> setNotificationSound(bool value) async =>
      (await _getPrefs()).setBool(keyNotificationSound, value);
  static Future<void> setRequirementAlerts(bool value) async =>
      (await _getPrefs()).setBool(keyRequirementAlerts, value);
  static Future<void> setTimelineAlerts(bool value) async =>
      (await _getPrefs()).setBool(keyTimelineAlerts, value);
  static Future<void> setChatAlerts(bool value) async =>
      (await _getPrefs()).setBool(keyChatAlerts, value);

  static Future<void> setMobileNumberPrivacy(bool value) async =>
      (await _getPrefs()).setBool(keyMobileNumberPrivacy, value);
  static Future<void> setEmailIdPrivacy(bool value) async =>
      (await _getPrefs()).setBool(keyEmailIdPrivacy, value);

  static Future<void> setAutoUpdateApp(bool value) async =>
      (await _getPrefs()).setBool(keyAutoUpdateApp, value);
  static Future<void> setAllowUpdatesOverAnyNetwork(bool value) async =>
      (await _getPrefs()).setBool(keyAllowUpdatesOverAnyNetwork, value);
  static Future<void> setNotifyUpdateAvailable(bool value) async =>
      (await _getPrefs()).setBool(keyNotifyUpdateAvailable, value);

  static Future<int> getSeenNotificationsCount() async =>
      (await _getPrefs()).getInt(keySeenNotificationsCount) ?? 0;

  static Future<void> setSeenNotificationsCount(int value) async =>
      (await _getPrefs()).setInt(keySeenNotificationsCount, value);

  static Future<String?> getLastSeenNotificationId() async =>
      (await _getPrefs()).getString(keyLastSeenNotificationId);

  static Future<void> setLastSeenNotificationId(String value) async =>
      (await _getPrefs()).setString(keyLastSeenNotificationId, value);
}

