/// Entity representing application user settings state.
class AppSettings {
  final bool notificationSound;
  final bool requirementAlerts;
  final bool timelineAlerts;
  final bool chatAlerts;
  final bool mobileNumberPrivacy;
  final bool emailIdPrivacy;
  final bool autoUpdateApp;
  final bool allowUpdatesOverAnyNetwork;
  final bool notifyUpdateAvailable;

  const AppSettings({
    required this.notificationSound,
    required this.requirementAlerts,
    required this.timelineAlerts,
    required this.chatAlerts,
    required this.mobileNumberPrivacy,
    required this.emailIdPrivacy,
    required this.autoUpdateApp,
    required this.allowUpdatesOverAnyNetwork,
    required this.notifyUpdateAvailable,
  });

  AppSettings copyWith({
    bool? notificationSound,
    bool? requirementAlerts,
    bool? timelineAlerts,
    bool? chatAlerts,
    bool? mobileNumberPrivacy,
    bool? emailIdPrivacy,
    bool? autoUpdateApp,
    bool? allowUpdatesOverAnyNetwork,
    bool? notifyUpdateAvailable,
  }) {
    return AppSettings(
      notificationSound: notificationSound ?? this.notificationSound,
      requirementAlerts: requirementAlerts ?? this.requirementAlerts,
      timelineAlerts: timelineAlerts ?? this.timelineAlerts,
      chatAlerts: chatAlerts ?? this.chatAlerts,
      mobileNumberPrivacy: mobileNumberPrivacy ?? this.mobileNumberPrivacy,
      emailIdPrivacy: emailIdPrivacy ?? this.emailIdPrivacy,
      autoUpdateApp: autoUpdateApp ?? this.autoUpdateApp,
      allowUpdatesOverAnyNetwork:
          allowUpdatesOverAnyNetwork ?? this.allowUpdatesOverAnyNetwork,
      notifyUpdateAvailable:
          notifyUpdateAvailable ?? this.notifyUpdateAvailable,
    );
  }
}
