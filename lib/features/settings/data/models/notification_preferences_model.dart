/// DTO Model for Notification Preferences API (`/notifications/preferences`).
class NotificationPreferencesModel {
  final String? id;
  final String? userId;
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

  const NotificationPreferencesModel({
    this.id,
    this.userId,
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
  });

  factory NotificationPreferencesModel.fromJson(Map<String, dynamic> json) {
    bool parseBool(dynamic val, {bool defaultValue = true}) {
      if (val == null) return defaultValue;
      if (val is bool) return val;
      if (val is num) return val == 1;
      if (val is String) {
        final lower = val.toLowerCase().trim();
        return lower == 'true' || lower == '1';
      }
      return defaultValue;
    }

    return NotificationPreferencesModel(
      id: json['id']?.toString(),
      userId: json['user_id']?.toString(),
      pushEnabled: parseBool(json['push_enabled']),
      emailEnabled: parseBool(json['email_enabled']),
      chatEnabled: parseBool(json['chat_enabled']),
      eventEnabled: parseBool(json['event_enabled']),
      circleEnabled: parseBool(json['circle_enabled']),
      businessEnabled: parseBool(json['business_enabled']),
      campaignEnabled: parseBool(json['campaign_enabled']),
      quietHoursStart: json['quiet_hours_start']?.toString(),
      quietHoursEnd: json['quiet_hours_end']?.toString(),
      config: json['config'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'push_enabled': pushEnabled,
      'email_enabled': emailEnabled,
      'chat_enabled': chatEnabled,
      'event_enabled': eventEnabled,
      'circle_enabled': circleEnabled,
      'business_enabled': businessEnabled,
      'campaign_enabled': campaignEnabled,
      if (quietHoursStart != null) 'quiet_hours_start': quietHoursStart,
      if (quietHoursEnd != null) 'quiet_hours_end': quietHoursEnd,
      if (config != null) 'config': config,
    };
  }
}
