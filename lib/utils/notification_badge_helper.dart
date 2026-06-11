import 'dart:io';
import 'package:app_badge_plus/app_badge_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// NotificationBadgeHelper
///
/// A utility class that updates the OS-level app icon badge count.
/// Works cross-platform on iOS and supported Android launchers.
class NotificationBadgeHelper {
  static const int _silentNotificationId = 888121;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  /// Updates the app icon badge count.
  /// Sets it to [count]. If [count] is 0 or negative, it clears the badge.
  static Future<void> updateBadgeCount(int count) async {
    final cleanCount = count < 0 ? 0 : count;
    try {
      // 1. Update the actual app badge using app_badge_plus
      final isSupported = await AppBadgePlus.isSupported();
      if (isSupported) {
        await AppBadgePlus.updateBadge(cleanCount);
        debugPrint('[Badge] App icon badge count updated via app_badge_plus to: $cleanCount');
      } else {
        debugPrint('[Badge] App icon badge count is not supported on this device/launcher via app_badge_plus');
      }

      // 2. On Android, manage the silent ongoing notification to keep the badge visible
      if (Platform.isAndroid) {
        if (cleanCount > 0) {
          final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
            'silent_badge_channel',
            'Silent Badge Notifications',
            channelDescription: 'Used to display unread badge counts on Android home screen',
            importance: Importance.min, // Low importance so it is minimized and silent
            priority: Priority.min,
            showWhen: false,
            enableVibration: false,
            playSound: false,
            onlyAlertOnce: true,
            ongoing: true, // Make it pinned/ongoing so it cannot be swiped away by user
            silent: true,
            number: cleanCount, // Set badge number value
          );

          await _localNotifications.show(
            id: _silentNotificationId,
            title: 'Unread Notifications',
            body: 'You have $cleanCount unread notifications in Unity',
            notificationDetails: NotificationDetails(android: androidDetails),
          );
          debugPrint('[Badge-Android] Displayed/Updated ongoing silent notification with count: $cleanCount');
        } else {
          await _localNotifications.cancel(id: _silentNotificationId);
          debugPrint('[Badge-Android] Cancelled ongoing silent notification');
        }
      }
    } catch (e) {
      debugPrint('[Badge] Error updating app icon badge count: $e');
    }
  }

  /// Clears the app icon badge.
  static Future<void> clearBadge() async {
    await updateBadgeCount(0);
  }
}
