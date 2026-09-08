/// Domain Entity representing user settings & notification preferences.
class AppSettings {
  // Remote Notification Preferences
  final bool pushEnabled;
  final bool emailEnabled;
  final bool chatEnabled;
  final bool eventEnabled;
  final bool circleEnabled;
  final bool businessEnabled;
  final bool campaignEnabled;
  final String? quietHoursStart;
  final String? quietHoursEnd;
  final dynamic config;

  // Local Device Settings
  final bool notificationSound;
  final bool autoUpdateApp;
  final bool allowUpdatesOverAnyNetwork;
  final bool notifyUpdateAvailable;

  const AppSettings({
    this.pushEnabled = true,
    this.emailEnabled = true,
    this.chatEnabled = true,
    this.eventEnabled = true,
    this.circleEnabled = true,
    this.businessEnabled = true,
    this.campaignEnabled = true,
    this.quietHoursStart,
    this.quietHoursEnd,
    this.config,
    this.notificationSound = true,
    this.autoUpdateApp = true,
    this.allowUpdatesOverAnyNetwork = false,
    this.notifyUpdateAvailable = true,
  });

  AppSettings copyWith({
    bool? pushEnabled,
    bool? emailEnabled,
    bool? chatEnabled,
    bool? eventEnabled,
    bool? circleEnabled,
    bool? businessEnabled,
    bool? campaignEnabled,
    String? quietHoursStart,
    String? quietHoursEnd,
    bool clearQuietHours = false,
    dynamic config,
    bool? notificationSound,
    bool? autoUpdateApp,
    bool? allowUpdatesOverAnyNetwork,
    bool? notifyUpdateAvailable,
  }) {
    return AppSettings(
      pushEnabled: pushEnabled ?? this.pushEnabled,
      emailEnabled: emailEnabled ?? this.emailEnabled,
      chatEnabled: chatEnabled ?? this.chatEnabled,
      eventEnabled: eventEnabled ?? this.eventEnabled,
      circleEnabled: circleEnabled ?? this.circleEnabled,
      businessEnabled: businessEnabled ?? this.businessEnabled,
      campaignEnabled: campaignEnabled ?? this.campaignEnabled,
      quietHoursStart:
          clearQuietHours ? null : (quietHoursStart ?? this.quietHoursStart),
      quietHoursEnd:
          clearQuietHours ? null : (quietHoursEnd ?? this.quietHoursEnd),
      config: config ?? this.config,
      notificationSound: notificationSound ?? this.notificationSound,
      autoUpdateApp: autoUpdateApp ?? this.autoUpdateApp,
      allowUpdatesOverAnyNetwork:
          allowUpdatesOverAnyNetwork ?? this.allowUpdatesOverAnyNetwork,
      notifyUpdateAvailable:
          notifyUpdateAvailable ?? this.notifyUpdateAvailable,
    );
  }
}
